import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../api/api_client.dart';
import '../../api/api_settings.dart';
import '../../preferences/user_getstorage.dart';
import '../../utils/app_colors.dart';
import '../../widget/states.dart';
import '../auth/login_screen.dart';
import '../booking/booking_details_screen.dart';
import '../booking/bookings_screen.dart';
import '../home/catalog_screen.dart';
import '../live/live_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _loading = true;
  String _error = '';
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  dynamic _unwrapList(dynamic value, [int depth = 0]) {
    if (depth > 6 || value == null) return value;

    if (value is Map) {
      for (final key in ['notifications', 'items', 'results', 'data']) {
        final nested = value[key];
        if (nested is List) return nested;
      }
      for (final key in ['data', 'result', 'payload']) {
        final nested = value[key];
        if (nested is Map) {
          final found = _unwrapList(nested, depth + 1);
          if (found is List) return found;
        }
      }
    }
    return value;
  }

  Future<void> load() async {
    if (!UserGetStorage().isLoggedIn) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'login';
        _items = [];
      });
      return;
    }

    if (mounted) {
      setState(() {
        _loading = true;
        _error = '';
      });
    }

    try {
      final response = await ApiClient.instance.get(
        ApiSettings.notifications,
        authenticated: true,
      );

      final list = _unwrapList(response['data']);
      _items = list is List
          ? list
          .whereType<Map>()
          .map((entry) => Map<String, dynamic>.from(entry))
          .toList()
          : <Map<String, dynamic>>[];
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
    }

    if (mounted) setState(() => _loading = false);
  }

  Future<void> readAll() async {
    if (_items.isEmpty) return;

    try {
      await ApiClient.instance.post(ApiSettings.readAllNotifications);
      await load();
    } catch (e) {
      Get.snackbar(
        'تعذّر تحديث الإشعارات',
        e.toString().replaceFirst('Exception: ', ''),
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  String _text(dynamic value, {String fallback = ''}) {
    if (value == null) return fallback;
    if (value is String || value is num || value is bool) {
      final text = value.toString().trim();
      if (text.isEmpty || text.toLowerCase() == 'null') return fallback;
      return text;
    }
    if (value is Map) {
      for (final key in ['label', 'title', 'message', 'text', 'value', 'url']) {
        final nested = value[key];
        if (nested != null && nested is! Map && nested is! List) {
          return _text(nested, fallback: fallback);
        }
      }
    }
    return fallback;
  }

  dynamic _first(Map<String, dynamic> notification, List<String> keys) {
    for (final key in keys) {
      final value = notification[key];
      if (value != null && value.toString().trim().isNotEmpty &&
          value.toString().toLowerCase() != 'null') {
        return value;
      }
    }
    return null;
  }

  bool _isRead(Map<String, dynamic> item) {
    final value = item['is_read'] ?? item['read'] ?? item['seen'];
    return item['read_at'] != null ||
        item['seen_at'] != null ||
        value == true ||
        value == 1 ||
        value.toString().toLowerCase() == 'true' ||
        value.toString() == '1';
  }

  String _dateText(Map<String, dynamic> item) {
    String formatDate(String raw) {
      final date = DateTime.tryParse(raw)?.toLocal();
      if (date == null) return raw;

      String two(int value) => value.toString().padLeft(2, '0');
      return '${two(date.day)}/${two(date.month)}/${date.year} · '
          '${two(date.hour)}:${two(date.minute)}';
    }

    final relative = _text(
      item['time_ago'] ?? item['created_at_human'] ?? item['relative_time'],
    );
    if (relative.isNotEmpty) {
      // Some API versions accidentally put an ISO timestamp in a field
      // intended for human-readable relative time. Format it locally instead
      // of displaying the raw "2026-10-27T09:38:01+00:00" string.
      return formatDate(relative);
    }

    final raw = _text(item['created_at'] ?? item['sent_at'] ?? item['timestamp']);
    if (raw.isEmpty) return '';
    return formatDate(raw);
  }

  String _destination(Map<String, dynamic> item) {
    final value = _first(item, [
      'url',
      'route',
      'deep_link',
      'deeplink',
      'action_url',
      'target_url',
      'link',
      'destination',
    ]);
    final direct = _text(value);
    if (direct.isNotEmpty) return direct;

    final action = item['data'] ?? item['payload'] ?? item['action'];
    if (action is Map) {
      final route = _text(
        action['url'] ??
            action['route'] ??
            action['path'] ??
            action['screen'] ??
            action['target'],
      );
      if (route.isNotEmpty) return route;

      final type = _text(action['type'] ?? action['action_type']).toLowerCase();
      final id = action['booking_id'] ??
          action['service_id'] ??
          action['staff_id'] ??
          action['id'] ??
          action['target_id'];

      if (type.contains('booking') || type.contains('appointment')) {
        return id == null ? 'bookings' : 'bookings/$id';
      }
      if (type.contains('queue') || type.contains('live')) return 'queue';
      if (type.contains('doctor') || type.contains('staff')) return 'staff';
      if (type.contains('service') || type.contains('catalog')) return 'services';
    }

    return '';
  }

  Future<void> _openDestination(String destination) async {
    final value = destination.trim();
    if (value.isEmpty) return;

    final uri = Uri.tryParse(value);
    if (uri != null &&
        uri.hasScheme &&
        (uri.scheme == 'https' || uri.scheme == 'http' ||
            uri.scheme == 'mailto' || uri.scheme == 'tel')) {
      try {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (e) {
        Get.snackbar(
          'تعذّر فتح الرابط',
          'تحققي من الرابط ثم حاولي مرة أخرى.',
          snackPosition: SnackPosition.BOTTOM,
        );
      }
      return;
    }

    final path = uri?.path ?? value;
    final route = path.toLowerCase().replaceFirst(RegExp(r'^/+'), '');
    final bookingId = RegExp(r'(?:bookings?|appointments?)/([^/?#]+)')
        .firstMatch(route)
        ?.group(1);

    if (bookingId != null && bookingId.isNotEmpty) {
      Get.to(
            () => BookingDetailsScreen(bookingId: bookingId),
        transition: Transition.rightToLeft,
      );
    } else if (route == 'bookings' || route == 'appointments') {
      Get.to(
            () => const BookingsScreen(),
        transition: Transition.rightToLeft,
      );
    } else if (route.contains('queue') || route.contains('live')) {
      Get.to(
            () => const LiveScreen(active: true),
        transition: Transition.rightToLeft,
      );
    } else if (route.contains('staff') ||
        route.contains('doctor') ||
        route.contains('team') ||
        route.contains('service') ||
        route.contains('catalog') ||
        route.contains('category')) {
      Get.to(
            () => CatalogScreen(doctors: route.contains('staff') ||
            route.contains('doctor') || route.contains('team')),
        transition: Transition.rightToLeft,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(

          backgroundColor: AppColors.background,
          foregroundColor: AppColors.ink,
          elevation: 0,
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text(
            'الإشعارات',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          actions: [
            TextButton(
              onPressed: _items.isEmpty || _loading ? null : readAll,
              child: const Text(
                'تعليم الكل كمقروء',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        body: _loading
            ? const LoadingState(label: 'جاري تحميل الإشعارات...')
            : _error == 'login'
            ? Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.lock_outline_rounded,
                  size: 50,
                  color: AppColors.primary,
                ),
                const SizedBox(height: 12),
                const Text(
                  'سجّلي الدخول لعرض إشعاراتك',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => Get.to(
                        () => LoginScreen(onAuthenticated: load),
                    transition: Transition.rightToLeft,
                  ),
                  child: const Text('تسجيل الدخول'),
                ),
              ],
            ),
          ),
        )
            : _error.isNotEmpty
            ? ErrorState(message: _error, onRetry: load)
            : _items.isEmpty
            ? const _EmptyNotifications()
            : RefreshIndicator(
          color: AppColors.primary,
          onRefresh: load,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
            itemCount: _items.length,
            separatorBuilder: (_, __) =>
            const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final item = _items[index];
              final title = _text(
                item['title'] ??
                    item['subject'] ??
                    item['type_label'] ??
                    item['heading'],
                fallback: 'إشعار جديد',
              );
              final body = _text(
                item['body'] ??
                    item['message'] ??
                    item['description'] ??
                    item['content'],
              );
              final read = _isRead(item);
              final destination = _destination(item);
              final date = _dateText(item);

              return Material(
                color: read
                    ? Colors.white
                    : AppColors.palePink,
                borderRadius: BorderRadius.circular(19),
                child: InkWell(
                  borderRadius: BorderRadius.circular(19),
                  onTap: destination.isEmpty
                      ? null
                      : () => _openDestination(destination),
                  child: Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(19),
                      border: Border.all(
                        color: AppColors.line,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 43,
                          height: 43,
                          decoration: BoxDecoration(
                            color: AppColors.primary
                                .withValues(alpha: .12),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.notifications_active_outlined,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      title,
                                      textAlign:
                                      TextAlign.right,
                                      style: const TextStyle(
                                        fontWeight:
                                        FontWeight.w900,
                                        color: AppColors.ink,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                  if (!read) ...[
                                    const SizedBox(width: 7),
                                    Container(
                                      width: 7,
                                      height: 7,
                                      decoration:
                                      const BoxDecoration(
                                        color:
                                        AppColors.primary,
                                        shape:
                                        BoxShape.circle,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              if (body.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  body,
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                    color: AppColors.muted,
                                    height: 1.6,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                              if (date.isNotEmpty) ...[
                                const SizedBox(height: 7),
                                Align(
                                  alignment:
                                  Alignment.centerRight,
                                  child: Text(
                                    date,
                                    textDirection:
                                    TextDirection.rtl,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                ),
                              ],
                              if (destination.isNotEmpty) ...[
                                const SizedBox(height: 9),
                                const Row(
                                  mainAxisSize:
                                  MainAxisSize.min,
                                  children: [
                                    Text(
                                      'عرض التفاصيل',
                                      style: TextStyle(
                                        color:
                                        AppColors.primary,
                                        fontWeight:
                                        FontWeight.w800,
                                        fontSize: 11,
                                      ),
                                    ),
                                    SizedBox(width: 4),
                                    Icon(
                                      Icons.arrow_forward_ios_outlined,
                                      size: 12,
                                      color:
                                      AppColors.primary,
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _EmptyNotifications extends StatelessWidget {
  const _EmptyNotifications();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: const BoxDecoration(
                color: AppColors.palePink,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.notifications_none_rounded,
                size: 40,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'لا توجد إشعارات حاليًا',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'ستظهر هنا تحديثات حجوزاتك ودورك',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}
