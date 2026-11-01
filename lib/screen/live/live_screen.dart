import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../api/api_client.dart';
import '../../api/api_settings.dart';
import '../../preferences/user_getstorage.dart';
import '../../utils/route_observer.dart';
import '../../widget/states.dart';
import '../auth/login_screen.dart';

class LiveScreen extends StatefulWidget {
  const LiveScreen({super.key, this.active = false});

  final bool active;

  @override
  State<LiveScreen> createState() => _LiveScreenState();
}

class _LiveScreenState extends State<LiveScreen> with RouteAware {
  bool loading = true;
  bool ticketLoading = false;
  bool takingNumber = false;
  bool cancellingTicket = false;

  String boardError = '';
  String ticketError = '';

  Map<String, dynamic> queue = {};
  Map<String, dynamic> placeInfo = {};
  Map<String, dynamic>? ticket;

  bool? _queueEnabled;
  bool? _placeOpenNow;

  bool _placeInfoLoaded = false;
  bool _placeInfoLoading = false;

  String placeInfoError = '';

  Timer? _poller;
  bool _requestRunning = false;
  Future<bool>? _ticketRefreshFuture;
  int _ticketMutationVersion = 0;

  PageRoute<dynamic>? _subscribedRoute;
  bool _routeCurrent = true;

  bool get _shouldPoll => widget.active && _routeCurrent;

  // Dori Live Screen Theme
  static const Color _bg = Color(0xFFF7FFFC);
  static const Color _rose = Color(0xFF238778);
  static const Color _roseDark = Color(0xFF1B6F65);
  static const Color _mint = Color(0xFFB7FBED);
  static const Color _green = Color(0xFF238778);
  static const Color _ink = Color(0xFF243B3A);
  static const Color _muted = Color(0xFF718583);
  static const Color _line = Color(0xFFDCEFEA);
  static const Color _pink = Color(0xFFFACBEF);

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final route = ModalRoute.of(context);

    if (route is PageRoute<dynamic> && route != _subscribedRoute) {
      if (_subscribedRoute != null) {
        doriRouteObserver.unsubscribe(this);
      }

      _subscribedRoute = route;
      _routeCurrent = route.isCurrent;

      doriRouteObserver.subscribe(this, route);

      if (_shouldPoll) {
        load();
        _startPolling();
      } else {
        _stopPolling();
      }
    }
  }

  @override
  void didUpdateWidget(covariant LiveScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (_shouldPoll && !oldWidget.active) {
      load();
      _startPolling();
    } else if (!_shouldPoll) {
      _stopPolling();
    }
  }

  @override
  void didPush() {
    _routeCurrent = true;

    if (_shouldPoll) {
      load();
      _startPolling();
    }
  }

  @override
  void didPushNext() {
    _routeCurrent = false;
    _stopPolling();
  }

  @override
  void didPopNext() {
    _routeCurrent = true;

    if (_shouldPoll) {
      load();
      _startPolling();
    }
  }

  @override
  void didPop() {
    _routeCurrent = false;
    _stopPolling();
  }

  void _startPolling() {
    _stopPolling();

    _poller = Timer.periodic(
      const Duration(seconds: 20),
          (_) {
        if (mounted && _shouldPoll) {
          load(silent: true);
        }
      },
    );
  }

  void _stopPolling() {
    _poller?.cancel();
    _poller = null;
  }

  @override
  void dispose() {
    doriRouteObserver.unsubscribe(this);
    _stopPolling();
    super.dispose();
  }

  dynamic _unwrapEnvelope(dynamic value) {
    var current = value;

    for (var i = 0; i < 4; i++) {
      if (current is Map && current.containsKey('data')) {
        final keys = current.keys.map((key) => '$key').toSet();

        const envelopeKeys = {
          'data',
          'meta',
          'message',
          'success',
        };

        if (keys.every(envelopeKeys.contains)) {
          current = current['data'];
          continue;
        }
      }

      break;
    }

    return current;
  }

  Map<String, dynamic>? _mapPayload(dynamic value) {
    final unwrapped = _unwrapEnvelope(value);

    if (unwrapped is! Map) return null;

    final map = Map<String, dynamic>.from(unwrapped);

    for (final key in [
      'ticket',
      'my_ticket',
      'queue_ticket',
      'current_ticket',
    ]) {
      final nested = map[key];

      if (nested is Map) {
        return Map<String, dynamic>.from(nested);
      }
    }

    return map;
  }

  Map<String, dynamic>? _boardPayload(dynamic value) {
    final unwrapped = _unwrapEnvelope(value);

    if (unwrapped is! Map) return null;

    var board = Map<String, dynamic>.from(unwrapped);

    for (final key in [
      'queue',
      'board',
      'queue_state',
      'stats',
      'summary',
    ]) {
      final nested = board[key];

      if (nested is Map) {
        board = Map<String, dynamic>.from(nested)
          ..addAll(board);
      }
    }

    return board;
  }

  Future<void> _loadPlaceInfo({bool force = false}) async {
    if (_placeInfoLoading || (_placeInfoLoaded && !force)) {
      return;
    }

    _placeInfoLoading = true;

    try {
      final result = await ApiClient.instance.get(
        ApiSettings.placeInfo,
        authenticated: false,
      );

      final payload = _unwrapEnvelope(result['data']);

      if (payload is Map) {
        placeInfo = Map<String, dynamic>.from(payload);

        final queueConfig = placeInfo['queue'];

        if (queueConfig is Map &&
            queueConfig['enabled'] is bool) {
          _queueEnabled = queueConfig['enabled'] as bool;
        } else {
          _queueEnabled = _readBool(
            queueConfig,
            [
              'enabled',
              'is_enabled',
              'queue_enabled',
            ],
          ) ??
              _readBool(
                placeInfo,
                [
                  'queue_enabled',
                  'is_queue_enabled',
                ],
              );
        }

        _placeOpenNow = placeInfo['open_now'] is bool
            ? placeInfo['open_now'] as bool
            : null;

        placeInfoError = '';
        _placeInfoLoaded = true;
      } else {
        placeInfoError = 'تعذر قراءة إعدادات المنشأة من الخادم.';
      }
    } catch (e) {
      placeInfoError = _message(e);
    } finally {
      _placeInfoLoading = false;
    }
  }

  bool? _readBool(dynamic source, List<String> keys) {
    if (source is! Map) return null;

    for (final key in keys) {
      final value = source[key];

      if (value is bool) return value;

      if (value is num && (value == 0 || value == 1)) {
        return value == 1;
      }

      if (value is String) {
        final normalized = value.trim().toLowerCase();

        if (normalized == 'true' ||
            normalized == '1' ||
            normalized == 'yes') {
          return true;
        }

        if (normalized == 'false' ||
            normalized == '0' ||
            normalized == 'no') {
          return false;
        }
      }
    }

    return null;
  }

  bool? get _effectiveQueueEnabled =>
      _queueEnabled ??
          _readBool(
            queue,
            [
              'enabled',
              'is_enabled',
              'queue_enabled',
            ],
          );

  bool? get _effectiveOpenNow =>
      _placeOpenNow ??
          _readBool(
            queue,
            [
              'is_open',
              'open_now',
              'queue_open',
              'accepting_tickets',
            ],
          );

  String? get _queueUnavailableReason {
    if (_effectiveQueueEnabled == false) {
      return 'الدور الحي غير مفعّل حاليًا في هذه المنشأة.';
    }

    if (_effectiveOpenNow == false) {
      return 'الاستقبال مغلق حاليًا. يمكنك أخذ رقم أثناء ساعات العمل فقط.';
    }

    return null;
  }

  String _message(Object error) {
    return error.toString().replaceFirst('Exception: ', '').trim();
  }

  Future<void> load({bool silent = false}) async {
    if (_requestRunning || !mounted) return;

    _requestRunning = true;

    setState(() {
      boardError = '';
      ticketError = '';

      if (!silent) {
        loading = true;
      }
    });

    try {
      await _loadPlaceInfo(force: !silent);

      try {
        final result = await ApiClient.instance.get(
          ApiSettings.queue,
          authenticated: false,
        );

        final payload = _boardPayload(result['data']);

        if (payload != null && payload.isNotEmpty) {
          queue = payload;
        } else {
          queue = {};
          boardError = 'وصل رد الدور من الخادم بصيغة غير متوقعة.';
        }
      } catch (e) {
        boardError = _message(e);
      }

      if (UserGetStorage().isLoggedIn) {
        await _refreshMyTicket();
      } else {
        ticket = null;
        ticketError = '';
      }
    } finally {
      _requestRunning = false;

      if (mounted) {
        setState(() {
          if (!silent) {
            loading = false;
          }
        });
      }
    }
  }

  Future<bool> _refreshMyTicket() {
    final inFlight = _ticketRefreshFuture;

    if (inFlight != null) return inFlight;

    final future = _performTicketRefresh();
    _ticketRefreshFuture = future;

    return future.whenComplete(() {
      if (identical(_ticketRefreshFuture, future)) {
        _ticketRefreshFuture = null;
      }
    });
  }

  Future<bool> _performTicketRefresh() async {
    if (!UserGetStorage().isLoggedIn) {
      ticket = null;
      ticketError = '';
      return true;
    }

    final version = _ticketMutationVersion;

    if (mounted) {
      setState(() => ticketLoading = true);
    }

    try {
      final result = await ApiClient.instance.get(
        ApiSettings.myTicket,
        authenticated: true,
      );

      final payload = _mapPayload(result['data']);

      if (version == _ticketMutationVersion) {
        ticket = payload != null && payload.isNotEmpty
            ? payload
            : null;

        ticketError = '';
      }

      return true;
    } catch (e) {
      if (version == _ticketMutationVersion) {
        ticketError = _message(e);
      }

      return false;
    } finally {
      if (mounted) {
        setState(() => ticketLoading = false);
      }
    }
  }

  dynamic _ticketId(Map<String, dynamic>? value) {
    return value?['id'] ??
        value?['ticket_id'] ??
        value?['queue_ticket_id'];
  }

  String _ticketStatus(Map<String, dynamic>? value) {
    return '${value?['status'] ?? value?['state'] ?? ''}'
        .trim()
        .toLowerCase();
  }

  bool get _hasActiveTicket {
    if (ticket == null || ticket!.isEmpty) return false;

    final status = _ticketStatus(ticket);

    if (const {
      'cancelled',
      'canceled',
      'expired',
      'completed',
      'served',
      'done',
    }.contains(status)) {
      return false;
    }

    return true;
  }

  Future<void> takeNumber() async {
    if (takingNumber || cancellingTicket) return;

    if (!UserGetStorage().isLoggedIn) {
      Get.to(
            () => LoginScreen(
          onAuthenticated: takeNumber,
        ),
      );
      return;
    }

    if (_hasActiveTicket) {
      Get.snackbar(
        'لديك رقم انتظار بالفعل',
        'يمكنك متابعة رقمك الحالي أو إلغاؤه قبل طلب رقم آخر.',
      );
      return;
    }

    setState(() => takingNumber = true);

    try {
      final verified = await _refreshMyTicket();

      if (!verified) {
        Get.snackbar(
          'تعذر التحقق من رقمك',
          ticketError.isEmpty
              ? 'لم نتمكن من معرفة ما إذا كان لديك رقم انتظار نشط. أعيدي المحاولة.'
              : ticketError,
        );
        return;
      }

      if (_hasActiveTicket) {
        Get.snackbar(
          'لديك رقم انتظار بالفعل',
          'تم استرجاع رقمك الحالي من الخادم.',
        );
        return;
      }

      final unavailableReason = _queueUnavailableReason;

      if (unavailableReason != null) {
        Get.snackbar(
          'الدور غير متاح',
          unavailableReason,
        );
        return;
      }

      final result = await ApiClient.instance.post(
        ApiSettings.queueTickets,
        {'service_id': null},
      );

      final created = _mapPayload(result['data']);
      final createdTicket = created;

      final createdLooksValid = createdTicket != null &&
          (_ticketId(createdTicket) != null ||
              createdTicket['label'] != null ||
              createdTicket['number'] != null);

      _ticketMutationVersion++;

      await load();

      if (!_hasActiveTicket && createdLooksValid) {
        ticket = createdTicket;

        if (mounted) {
          setState(() {});
        }
      }

      if (!_hasActiveTicket) {
        throw const ApiException(
          'استجاب الخادم لطلب أخذ الرقم لكن لم نتمكن من التحقق من رقم انتظار صالح. حدّثي الشاشة قبل إعادة المحاولة.',
        );
      }

      Get.snackbar(
        'تم أخذ الرقم',
        'تم تأكيد رقم الانتظار من الخادم.',
      );
    } catch (e) {
      Get.snackbar(
        'تعذر أخذ الرقم',
        _message(e),
      );
    } finally {
      if (mounted) {
        setState(() => takingNumber = false);
      }
    }
  }

  Future<void> cancelTicket() async {
    final id = _ticketId(ticket);

    if (id == null || cancellingTicket) {
      if (id == null) {
        Get.snackbar(
          'تعذر إلغاء الرقم',
          'لم يرجع الخادم معرّف رقم الانتظار. حدّثي البيانات أولًا.',
        );
      }
      return;
    }

    final accepted = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إلغاء رقم الدور'),
        content: const Text(
          'هل تريدين إلغاء رقم الانتظار الحالي؟ لا يمكن التراجع عن هذه العملية بعد تأكيدها.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('العودة'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _rose,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('تأكيد الإلغاء'),
          ),
        ],
      ),
    );

    if (accepted != true || !mounted) return;

    setState(() => cancellingTicket = true);

    try {
      await ApiClient.instance.post(
        ApiSettings.cancelTicket(id),
      );

      _ticketMutationVersion++;
      ticket = null;

      if (mounted) {
        setState(() {});
      }

      await load();

      Get.snackbar(
        'تم إلغاء الرقم',
        'أكد الخادم إلغاء رقم الانتظار.',
        backgroundColor: Colors.white,
        colorText: _ink,
      );
    } catch (e) {
      Get.snackbar(
        'تعذر إلغاء الرقم',
        _message(e),
      );
    } finally {
      if (mounted) {
        setState(() => cancellingTicket = false);
      }
    }
  }

  String _displayValue(
      dynamic current, {
        required String emptyListLabel,
      }) {
    if (current == null) return '—';

    if (current is List) {
      if (current.isEmpty) return emptyListLabel;

      final values = current
          .map(
            (item) => _displayValue(
          item,
          emptyListLabel: emptyListLabel,
        ),
      )
          .where(
            (item) =>
        item.isNotEmpty &&
            item != '—' &&
            item != emptyListLabel,
      )
          .toList();

      return values.isEmpty ? emptyListLabel : values.join('، ');
    }

    if (current is Map) {
      final map = Map<String, dynamic>.from(current);

      for (final key in [
        'label',
        'number',
        'ticket_number',
        'now_serving_label',
        'current_number',
        'value',
        'display',
        'name',
        'code',
        'title',
      ]) {
        final nested = map[key];

        if (nested != null &&
            nested is! Map &&
            nested is! List) {
          final text = nested.toString().trim();

          if (text.isNotEmpty) return text;
        }
      }

      for (final key in [
        'ticket',
        'current',
        'now_serving',
        'serving',
        'data',
      ]) {
        if (map[key] != null) {
          final text = _displayValue(
            map[key],
            emptyListLabel: emptyListLabel,
          );

          if (text.isNotEmpty && text != '—') {
            return text;
          }
        }
      }

      return '—';
    }

    if (current is bool) {
      return current ? 'نعم' : 'لا';
    }

    final text = current.toString().trim();

    return text.isEmpty ? '—' : text;
  }

  String value(
      List<String> keys, {
        String fallback = '—',
        String emptyListLabel = '—',
      }) {
    for (final key in keys) {
      if (!queue.containsKey(key)) continue;

      final current = queue[key];

      if (current == null) continue;

      return _displayValue(
        current,
        emptyListLabel: emptyListLabel,
      );
    }

    return fallback;
  }

  String get _servingValue => value(
    [
      'now_serving_label',
      'now_serving',
      'current_number',
      'serving_now',
    ],
    fallback: '—',
    emptyListLabel: 'لا أحد الآن',
  );

  String get _waitingValue => value(
    [
      'waiting_count',
      'waiting',
      'people_waiting',
      'queue_length',
    ],
    fallback: '—',
    emptyListLabel: '0',
  );

  String get _estimatedWaitValue {
    final raw = _firstQueueValue([
      'estimated_wait_minutes',
      'estimated_wait',
      'wait_minutes',
    ]);

    if (raw == null) return '—';

    final text = _displayValue(
      raw,
      emptyListLabel: '',
    );

    if (text.isEmpty || text == '—') return '—';

    if (RegExp(
      r'دقيقة|دقائق|\bmin(?:ute)?s?\b|\bد\b',
      caseSensitive: false,
    ).hasMatch(text)) {
      return text;
    }

    return '$text د';
  }

  dynamic _firstQueueValue(List<String> keys) {
    for (final key in keys) {
      if (queue[key] != null) return queue[key];
    }

    return null;
  }

  String get _queueStatusText {
    final unavailable = _queueUnavailableReason;

    if (unavailable != null) return unavailable;

    final serverStatus = value(
      [
        'status_label',
        'queue_status_label',
        'label',
        'message',
      ],
      fallback: '',
    );

    if (serverStatus.isNotEmpty && serverStatus != '—') {
      return serverStatus;
    }

    return 'تم تحميل معلومات الدور من الخادم';
  }

  // ---------------------------------------------------------
  // UI
  // ---------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: _bg,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 19,
              color: _ink,
            ),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text(
            'المباشر',
            style: TextStyle(
              color: _ink,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          actions: [
            IconButton(
              tooltip: 'تحديث البيانات',
              onPressed: loading ? null : load,
              icon: const Icon(
                Icons.refresh_rounded,
                color: _rose,
              ),
            ),
          ],
        ),
        body: loading && queue.isEmpty && boardError.isEmpty
            ? const LoadingState(
          label: 'جارٍ تحميل لوحة الدور...',
        )
            : boardError.isNotEmpty &&
            queue.isEmpty &&
            !_hasActiveTicket
            ? ErrorState(
          message: boardError,
          onRetry: () => load(),
        )
            : RefreshIndicator(
          color: _rose,
          backgroundColor: Colors.white,
          onRefresh: () => load(),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              16,
              12,
              16,
              25,
            ),
            children: [
              // Header
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'الدور الحي',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.bolt_rounded,
                    color: _rose,
                    size: 23,
                  ),
                ],
              ),

              const SizedBox(height: 13),

              if (boardError.isNotEmpty)
                _inlineNotice(
                  boardError,
                  onRetry: load,
                  danger: true,
                ),

              // Statistics card
              Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 13,
                  horizontal: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(color: _line),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _metric(
                            'يُخدم الآن',
                            _servingValue,
                          ),
                        ),
                        _metricDivider(),
                        Expanded(
                          child: _metric(
                            'بانتظار',
                            _waitingValue,
                          ),
                        ),
                        _metricDivider(),
                        Expanded(
                          child: _metric(
                            'الانتظار',
                            _estimatedWaitValue,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 9),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        _queueUnavailableReason ??
                            'الدور متاح للاستقبال',
                        style: TextStyle(
                          color: _queueUnavailableReason != null
                              ? Colors.red
                              : _green,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Personal ticket
              if (_hasActiveTicket)
                _myTicketCard()
              else if (_queueUnavailableReason != null)
                _actionButton(
                  label: _effectiveQueueEnabled == false
                      ? 'الدور الحي غير مفعّل'
                      : 'الاستقبال مغلق حاليًا',
                  icon: Icons.event_busy_rounded,
                  onPressed: null,
                )
              else if (!UserGetStorage().isLoggedIn)
                  _actionButton(
                    label: 'سجّلي الدخول لأخذ رقم',
                    icon: Icons.login_rounded,
                    onPressed: takeNumber,
                  )
                else
                  _actionButton(
                    label: takingNumber
                        ? 'جارٍ تأكيد رقمك...'
                        : 'احصلي على رقم انتظار',
                    icon: Icons.add_rounded,
                    onPressed: takingNumber || ticketLoading
                        ? null
                        : takeNumber,
                  ),

              const SizedBox(height: 19),

              // Waiting list title
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'قائمة الانتظار',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: load,
                    icon: const Icon(
                      Icons.refresh_rounded,
                      color: _muted,
                      size: 19,
                    ),
                  ),
                  const Icon(
                    Icons.notifications_active_rounded,
                    color: _rose,
                    size: 19,
                  ),
                ],
              ),

              const SizedBox(height: 5),

              // Current queue information
              _queueCard(),

              const SizedBox(height: 12),

              if (ticketError.isNotEmpty)
                _inlineNotice(
                  'تعذّر تحديث رقمك الشخصي: $ticketError',
                  onRetry: () async {
                    await _refreshMyTicket();
                  },
                  danger: true,
                ),

              if (ticketLoading &&
                  UserGetStorage().isLoggedIn)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: LinearProgressIndicator(
                    color: _rose,
                    minHeight: 2,
                  ),
                ),

              // Information box
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: _pink,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.favorite_rounded,
                      color: _rose,
                      size: 19,
                    ),
                    SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        'تابعي دورك مباشرة من التطبيق. يتم تحديث معلومات الانتظار تلقائيًا كل 20 ثانية.',
                        style: TextStyle(
                          color: _ink,
                          fontSize: 11,
                          height: 1.7,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              if (placeInfoError.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  placeInfoError,
                  style: const TextStyle(
                    color: Colors.red,
                    fontSize: 11,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _metricDivider() {
    return Container(
      height: 38,
      width: 1,
      color: _line,
    );
  }

  Widget _metric(String label, String text) {
    return Column(
      children: [
        Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w900,
            color: _ink,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 10,
            color: _muted,
            height: 1.3,
          ),
        ),
      ],
    );
  }

  Widget _myTicketCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            _roseDark,
            _rose,
          ],
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
        ),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'رقم انتظارك',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${ticket!['label'] ?? ticket!['number'] ?? ticket!['ticket_number'] ?? '—'}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 29,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${ticket!['ahead'] ?? ticket!['people_ahead'] ?? '—'}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const Text(
                    'أشخاص أمامك',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Fixed-width row to prevent infinite-width button constraints.
          Row(
            children: [
              Expanded(
                child: Text(
                  'وقت الانتظار المتوقع: ${ticket!['estimated_wait_minutes'] ?? ticket!['estimated_wait'] ?? '—'} دقيقة',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                  ),
                ),
              ),

              // FIX: Give the button a finite width.
              SizedBox(
                width: 112,
                child: OutlinedButton(
                  onPressed: cancellingTicket ? null : cancelTicket,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white70),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 40),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: cancellingTicket
                      ? const SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : const Text(
                    'إلغاء رقمي',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _actionButton({
    required String label,
    required IconData icon,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      height: 49,
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: takingNumber
            ? const SizedBox(
          width: 17,
          height: 17,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: Colors.white,
          ),
        )
            : Icon(icon, size: 19),
        label: Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w900,
          ),
        ),
        style: FilledButton.styleFrom(
          backgroundColor: _rose,
          disabledBackgroundColor: _line,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  Widget _queueCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: _mint,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'الدور الحالي',
                  style: TextStyle(
                    color: _green,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const Spacer(),
              const Text(
                'يُخدم الآن',
                style: TextStyle(
                  color: _ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFB7FBED),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.access_time_rounded,
                  color: _green,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'الرقم الحالي: $_servingValue',
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'عدد المنتظرين: $_waitingValue',
                        style: const TextStyle(
                          color: _green,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.info_outline_rounded,
                color: _rose,
                size: 16,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _queueStatusText,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 10,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _inlineNotice(
      String message, {
        required Future<void> Function() onRetry,
        bool danger = false,
      }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: danger
            ? const Color(0xFFFBE3E1)
            : _mint,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              message,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: danger ? Colors.red : _green,
                fontSize: 11,
                height: 1.5,
              ),
            ),
          ),
          IconButton(
            onPressed: onRetry,
            icon: Icon(
              Icons.refresh_rounded,
              color: danger ? Colors.red : _green,
            ),
          ),
        ],
      ),
    );
  }
}
