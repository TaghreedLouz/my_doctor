import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../preferences/user_getstorage.dart';
import 'api_settings.dart';

/// Single transport layer for every API call. All methods decode the same
/// {success,message,data,meta} envelope and throw a readable API exception.
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final String? code;
  final dynamic details;
  final String? serverMessage;
  const ApiException(this.message, {this.statusCode, this.code, this.details, this.serverMessage});

  /// Keep technical response details available to controllers for decisions,
  /// but never accidentally render them in a user-facing snackbar.
  @override
  String toString() => message;
}

class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();
  final _storage = UserGetStorage();
  final http.Client _http = http.Client();

  Map<String, String> _headers({bool authenticated = true}) => {
    'Accept': 'application/json',
    'Accept-Language': 'ar',
    if (authenticated && _storage.getToken().isNotEmpty)
      'Authorization': 'Bearer ${_storage.getToken()}',
  };

  Future<Map<String, dynamic>> get(String url, {Map<String, String>? query, bool authenticated = false}) =>
      _send('GET', url, query: query, authenticated: authenticated);
  Future<Map<String, dynamic>> post(String url, [Map<String, dynamic>? body]) =>
      _send('POST', url, body: body, authenticated: true);
  Future<Map<String, dynamic>> postPublic(String url, [Map<String, dynamic>? body]) =>
      _send('POST', url, body: body, authenticated: false);
  Future<Map<String, dynamic>> put(String url, [Map<String, dynamic>? body]) =>
      _send('PUT', url, body: body, authenticated: true);
  Future<Map<String, dynamic>> delete(String url, {Map<String, dynamic>? body, bool authenticated = true}) =>
      _send('DELETE', url, body: body, authenticated: authenticated);

  Future<Map<String, dynamic>> _send(String method, String url,
      {Map<String, String>? query, Map<String, dynamic>? body, bool authenticated = true}) async {
    try {
      final base = Uri.parse(url);
      final uri = query == null || query.isEmpty
          ? base
          : base.replace(queryParameters: {...base.queryParameters, ...query});
      final headers = _headers(authenticated: authenticated);
      if (body != null) headers['Content-Type'] = 'application/json; charset=UTF-8';
      late http.Response response;
      final encodedBody = body == null ? null : jsonEncode(body);
      switch (method) {
        case 'GET': response = await _http.get(uri, headers: headers).timeout(ApiSettings.timeout); break;
        case 'POST': response = await _http.post(uri, headers: headers, body: encodedBody).timeout(ApiSettings.timeout); break;
        case 'PUT': response = await _http.put(uri, headers: headers, body: encodedBody).timeout(ApiSettings.timeout); break;
        case 'DELETE': response = await _http.delete(uri, headers: headers, body: encodedBody).timeout(ApiSettings.timeout); break;
        default: throw ApiException('طريقة الطلب غير مدعومة: $method');
      }
      return _decode(response);
    } on TimeoutException {
      throw const ApiException('انتهت مهلة الاتصال بالخادم. تحققي من الاتصال ثم أعيدي المحاولة.');
    } on SocketException {
      throw const ApiException('تعذّر الوصول إلى الخادم. تحققي من اتصال الإنترنت ثم أعيدي المحاولة.');
    } on http.ClientException {
      throw const ApiException('تعذّر الاتصال بالخادم. تحققي من الاتصال ثم أعيدي المحاولة.');
    } on HttpException {
      throw const ApiException('تعذّر استكمال الاتصال بالخادم. حاولي مرة أخرى.');
    } on HandshakeException {
      throw const ApiException('تعذّر إنشاء اتصال آمن بالخادم.');
    } on FormatException {
      throw const ApiException('وصل رد غير مفهوم من الخادم.');
    }
  }

  Map<String, dynamic> _decode(http.Response response) {
    dynamic decoded;
    try {
      decoded = response.bodyBytes.isEmpty ? <String, dynamic>{} : jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw ApiException('وصل رد غير مفهوم من الخادم. حاولي مرة أخرى لاحقًا.', statusCode: response.statusCode);
    }
    final map = decoded is Map ? Map<String, dynamic>.from(decoded) : <String, dynamic>{'data': decoded};
    final httpOk = response.statusCode >= 200 && response.statusCode < 300;
    final envelopeOk = map['success'] == true;
    if (!httpOk || !envelopeOk) {
      final error = map['error'];
      final details = error is Map ? error['details'] : null;
      final code = error is Map ? error['code']?.toString() : null;
      final serverMessage = map['message']?.toString();
      final message = _translatedError(
        status: response.statusCode,
        code: code,
        serverMessage: serverMessage,
        details: details,
        httpOk: httpOk,
      );
      // Do not log response bodies or request payloads; they may contain
      // personal data. Status and error code are enough for diagnostics.
      debugPrint('My Doctor API failure: HTTP ${response.statusCode}; code=${code ?? '—'}');
      throw ApiException(
        message,
        statusCode: response.statusCode,
        code: code,
        details: details,
        serverMessage: serverMessage,
      );
    }
    // The documented API contract always returns success=true for a
    // successful response. Never turn an unrecognized 2xx response into success.
    return map;
  }

  String _translatedError({
    required int status,
    required String? code,
    required String? serverMessage,
    required dynamic details,
    required bool httpOk,
  }) {
    final normalizedCode = (code ?? '').trim().toUpperCase();
    switch (normalizedCode) {
      case 'SLOT_UNAVAILABLE':
        return 'هذا الموعد لم يعد متاحًا. اختاري وقتًا بديلًا ثم أعيدي المحاولة.';
      case 'SLOT_TAKEN':
        return 'سبقك مستخدم آخر إلى هذا الموعد. اختاري وقتًا آخر.';
    }

    if (status == 422) {
      final validation = _validationMessage(details);
      if (validation.isNotEmpty) return validation;
      return _safeServerMessage(serverMessage) ?? 'راجعي البيانات المدخلة ثم حاولي مرة أخرى.';
    }

    // Preserve useful Arabic messages supplied by the backend, but never
    // surface serialized JSON, stack traces, SQL fragments or giant payloads.
    final safeServerMessage = _safeServerMessage(serverMessage);
    if (safeServerMessage != null) return safeServerMessage;
    if (!httpOk && serverMessage != null && serverMessage.trim().isNotEmpty) {
      final lower = serverMessage.toLowerCase();
      if (lower.contains('unauthenticated') || lower.contains('token')) {
        return 'انتهت جلسة الدخول أو لم يعد رمز الدخول صالحًا. سجّلي الدخول مجددًا.';
      }
      if (lower.contains('not found')) return 'لم يتم العثور على البيانات المطلوبة.';
      if (lower.contains('too many')) return 'تم إرسال طلبات كثيرة خلال وقت قصير. حاولي بعد قليل.';
      if (lower.contains('closed') || lower.contains('outside business hours')) {
        return 'الاستقبال مغلق حاليًا. تحققي من ساعات عمل المنشأة ثم حاولي لاحقًا.';
      }
      if (lower.contains('queue') && (lower.contains('disabled') || lower.contains('inactive'))) {
        return 'الدور الحي غير مفعّل حاليًا في هذه المنشأة.';
      }
    }
    if (httpOk) return 'رد الخادم لا يؤكد نجاح العملية، لذلك لم يتم اعتمادها.';
    return _statusMessage(status);
  }

  String? _safeServerMessage(String? message) {
    if (!_isArabic(message)) return null;
    final value = message!.trim();
    if (value.isEmpty || value.length > 240) return null;
    final lower = value.toLowerCase();
    if (value.contains('{') || value.contains('}') || value.contains('[') || value.contains(']') ||
        lower.contains('stack trace') || lower.contains(' at ') || lower.contains('select ') ||
        lower.contains('insert into') || lower.contains('sqlstate') || lower.contains('exception:')) {
      return null;
    }
    return value;
  }

  String _validationMessage(dynamic details) {
    if (details is! Map) return '';
    dynamic errors = details['errors'] ?? details['fields'] ?? details['validation_errors'];
    if (errors == null && details.keys.any((key) => const {
      'name', 'email', 'phone', 'password', 'password_confirmation', 'service_id',
      'staff_id', 'starts_at', 'date', 'answers', 'coupon_code', 'rating'
    }.contains('$key'))) {
      errors = details;
    }
    if (errors is! Map) return '';
    final parts = <String>[];
    for (final entry in errors.entries) {
      final field = _fieldLabel('${entry.key}');
      final raw = entry.value;
      final messages = raw is List ? raw : [raw];
      String? first;
      for (final candidate in messages) {
        if (candidate != null && '$candidate'.trim().isNotEmpty) {
          first = '$candidate';
          break;
        }
      }
      if (first == null) continue;
      parts.add('$field: ${_safeServerMessage(first) ?? 'تحققي من هذه القيمة.'}');
      if (parts.length >= 4) break;
    }
    return parts.join('\n');
  }

  String _fieldLabel(String key) {
    switch (key) {
      case 'name': return 'الاسم';
      case 'email': return 'البريد الإلكتروني';
      case 'phone': return 'رقم الهاتف';
      case 'password':
      case 'password_confirmation': return 'كلمة المرور';
      case 'service_id': return 'الخدمة';
      case 'staff_id': return 'الطبيب';
      case 'starts_at': return 'الموعد';
      case 'date': return 'التاريخ';
      case 'answers': return 'معلومات الحجز';
      case 'coupon_code': return 'كود الخصم';
      case 'rating': return 'التقييم';
      default: return key.replaceAll('_', ' ');
    }
  }

  bool _isArabic(String? value) => value != null && RegExp(r'[\u0600-\u06FF]').hasMatch(value);

  String _statusMessage(int status) {
    switch (status) {
      case 400: return 'تعذر فهم الطلب. راجعي البيانات ثم حاولي مجددًا.';
      case 401: return 'يلزم تسجيل الدخول أو أن جلسة الدخول انتهت.';
      case 403: return 'ليست لديك صلاحية لتنفيذ هذه العملية.';
      case 404: return 'لم يتم العثور على البيانات المطلوبة.';
      case 409: return 'تعارض الطلب مع الحالة الحالية. حدّثي البيانات وحاولي مجددًا.';
      case 422: return 'راجعي البيانات المدخلة ثم حاولي مرة أخرى.';
      case 429: return 'تم إرسال طلبات كثيرة خلال وقت قصير. حاولي بعد قليل.';
      case 500:
      case 502:
      case 503:
      case 504: return 'الخادم يواجه مشكلة مؤقتة. حاولي مرة أخرى لاحقًا.';
      default: return 'تعذّر إتمام الطلب. حاولي مرة أخرى.';
    }
  }
}
