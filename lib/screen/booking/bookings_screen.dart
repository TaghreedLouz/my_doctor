import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../getx_controller/booking_getx_controller.dart';
import '../../getx_controller/auth_getx_controller.dart';
import '../../preferences/user_getstorage.dart';
import '../auth/login_screen.dart';
import 'booking_details_screen.dart';

class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key});

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  String scope = 'upcoming';

  // Dori Mint & Pink Theme
  static const Color _bg = Color(0xFFF7FFFC);
  static const Color _ink = Color(0xFF243B3A);
  static const Color _primary = Color(0xFF238778);
  static const Color _muted = Color(0xFF718583);

  @override
  void initState() {
    super.initState();

    if (UserGetStorage().isLoggedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;

        Get.find<BookingGetxController>().fetchBookings(
          scope: scope,
        );
      });
    }
  }

  Future<void> _refresh(BookingGetxController controller) async {
    await controller.fetchBookings(scope: scope);
  }

  String _text(dynamic value, [String fallback = '']) {
    if (value == null) return fallback;

    if (value is Map) {
      return _text(
        value['label'] ??
            value['formatted'] ??
            value['name'] ??
            value['title'] ??
            value['value'],
        fallback,
      );
    }

    final result = value.toString().trim();

    if (result.isEmpty || result.toLowerCase() == 'null') {
      return fallback;
    }

    return result;
  }

  String _first(
      Map<String, dynamic> raw,
      List<String> keys, {
        String fallback = '',
      }) {
    for (final key in keys) {
      final value = _text(raw[key]);

      if (value.isNotEmpty) return value;
    }

    return fallback;
  }

  String _date(Map<String, dynamic> raw) {
    final direct = _first(raw, [
      'appointment_label',
      'date_label',
      'formatted_date',
      'appointment_date_label',
      'scheduled_at_label',
    ]);

    if (direct.isNotEmpty) return direct;

    final date = _first(raw, [
      'appointment_date',
      'booking_date',
      'scheduled_date',
      'date',
      'starts_at',
      'start_at',
      'appointment_at',
    ]);

    final time = _first(raw, [
      'appointment_time',
      'booking_time',
      'start_time',
      'time',
      'formatted_time',
    ]);

    if (date.isEmpty) return time;
    if (time.isEmpty || date.contains(time)) return date;

    return '$date · $time';
  }

  String _doctor(Map<String, dynamic> raw) {
    final direct = _first(raw, [
      'doctor_name',
      'staff_name',
      'provider_name',
      'practitioner_name',
      'employee_name',
      'specialist_name',
    ]);

    if (direct.isNotEmpty) return direct;

    for (final key in [
      'doctor',
      'staff',
      'provider',
      'practitioner',
    ]) {
      final value = raw[key];

      if (value is Map) {
        final name = _first(
          Map<String, dynamic>.from(value),
          ['name', 'full_name', 'display_name'],
        );

        if (name.isNotEmpty) return name;
      }
    }

    return '';
  }

  String _status(Map<String, dynamic> raw) {
    return _first(
      raw,
      [
        'status_label',
        'booking_status_label',
        'status_name',
        'status',
        'booking_status',
      ],
      fallback: 'pending',
    );
  }

  _BookingStatusStyle _statusStyle(Map<String, dynamic> raw) {
    final status = _status(raw).toLowerCase();

    if (status.contains('complete') ||
        status.contains('مكتمل') ||
        status.contains('منتهي') ||
        status.contains('تمت الزيارة')) {
      return const _BookingStatusStyle(
        label: 'مكتمل',
        foreground: Color(0xFF238778),
        background: Color(0xFFB7FBED),
        icon: Icons.check_circle_rounded,
      );
    }

    if (status.contains('cancel') ||
        status.contains('ملغي') ||
        status.contains('ملغى')) {
      return const _BookingStatusStyle(
        label: 'ملغي',
        foreground: Color(0xFFC74343),
        background: Color(0xFFFBE3E1),
        icon: Icons.cancel_rounded,
      );
    }

    if (status.contains('offer') ||
        status.contains('waiting') ||
        status.contains('pending') ||
        status.contains('awaiting') ||
        status.contains('انتظار') ||
        status.contains('بانتظار')) {
      return const _BookingStatusStyle(
        label: 'بانتظار التأكيد',
        foreground: Color(0xFFB87815),
        background: Color(0xFFFFF0D9),
        icon: Icons.schedule_rounded,
      );
    }

    if (status.contains('confirm') ||
        status.contains('approved') ||
        status.contains('مؤكد') ||
        status.contains('مؤكّد') ||
        status.contains('booked')) {
      return const _BookingStatusStyle(
        label: 'مؤكد',
        foreground: Color(0xFF238778),
        background: Color(0xFFB7FBED),
        icon: Icons.check_circle_rounded,
      );
    }

    return _BookingStatusStyle(
      label: status == 'pending' ? 'بانتظار التأكيد' : _status(raw),
      foreground: const Color(0xFFB87815),
      background: const Color(0xFFFFF0D9),
      icon: Icons.schedule_rounded,
    );
  }

  void _openDetails(dynamic id) {
    if (id == null || '$id'.trim().isEmpty) {
      Get.snackbar(
        'تعذّر فتح الحجز',
        'لم يرجع الخادم رقم الحجز.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    Get.to(
          () => BookingDetailsScreen(bookingId: id),
      transition: Transition.rightToLeft,
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<BookingGetxController>();
    final auth = Get.find<AuthGetxController>();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Obx(() {
        auth.user.value;

        if (!auth.loggedIn) {
          return Scaffold(
            backgroundColor: _bg,
            appBar: _appBar(controller),
            body: _LoginPrompt(
              onLogin: () {
                Get.to(
                      () => LoginScreen(
                    onAuthenticated: () async {
                      await controller.fetchBookings(
                        scope: scope,
                      );
                    },
                  ),
                  transition: Transition.rightToLeft,
                );
              },
            ),
          );
        }

        return Scaffold(
          backgroundColor: _bg,
          appBar: _appBar(controller),
          body: Column(
            children: [
              _ScopeSelector(
                scope: scope,
                onChanged: (value) {
                  if (value == scope) return;

                  setState(() => scope = value);
                  controller.fetchBookings(scope: value);
                },
              ),
              Expanded(
                child: Obx(() {
                  if (controller.loading.value &&
                      controller.bookings.isEmpty) {
                    return const _BookingsLoading();
                  }

                  if (controller.error.isNotEmpty &&
                      controller.bookings.isEmpty) {
                    return _BookingsError(
                      message: controller.error.value,
                      onRetry: () => _refresh(controller),
                    );
                  }

                  if (controller.bookings.isEmpty) {
                    return _NoBookings(
                      scope: scope,
                      onRefresh: () => _refresh(controller),
                    );
                  }

                  return RefreshIndicator(
                    color: _primary,
                    backgroundColor: Colors.white,
                    onRefresh: () => _refresh(controller),
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                      itemCount: controller.bookings.length,
                      separatorBuilder: (context, index) =>
                      const SizedBox(height: 11),
                      itemBuilder: (context, index) {
                        final booking = controller.bookings[index];

                        return _BookingCard(
                          title: booking.name,
                          date: _date(booking.raw),
                          doctor: _doctor(booking.raw),
                          bookingNumber: _first(
                            booking.raw,
                            [
                              'booking_number',
                              'booking_code',
                              'reference',
                              'code',
                              'number',
                            ],
                            fallback: booking.raw['id'] == null
                                ? ''
                                : '#${booking.raw['id']}',
                          ),
                          status: _statusStyle(booking.raw),
                          onTap: () => _openDetails(booking.raw['id']),
                        );
                      },
                    ),
                  );
                }),
              ),
            ],
          ),
        );
      }),
    );
  }

  PreferredSizeWidget _appBar(BookingGetxController controller) {
    return AppBar(
      backgroundColor: _bg,
      foregroundColor: _ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      title: const Text(
        'حجوزاتي',
        style: TextStyle(
          color: _ink,
          fontSize: 19,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _BookingStatusStyle {
  const _BookingStatusStyle({
    required this.label,
    required this.foreground,
    required this.background,
    required this.icon,
  });

  final String label;
  final Color foreground;
  final Color background;
  final IconData icon;
}

class _ScopeSelector extends StatelessWidget {
  const _ScopeSelector({
    required this.scope,
    required this.onChanged,
  });

  final String scope;
  final ValueChanged<String> onChanged;

  static const Color _primary = Color(0xFF238778);
  static const Color _muted = Color(0xFF718583);
  static const Color _border = Color(0xFFDCEFEA);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: _border),
        ),
      ),
      child: Row(
        children: [
          _tab(title: 'السابقة', value: 'past'),
          _tab(title: 'القادمة', value: 'upcoming'),
        ],
      ),
    );
  }

  Widget _tab({
    required String title,
    required String value,
  }) {
    final selected = scope == value;

    return Expanded(
      child: InkWell(
        onTap: () => onChanged(value),
        child: Padding(
          padding: const EdgeInsets.only(top: 15),
          child: Column(
            children: [
              Text(
                title,
                style: TextStyle(
                  color: selected ? _primary : _muted,
                  fontSize: 13,
                  fontWeight:
                  selected ? FontWeight.w900 : FontWeight.w600,
                ),
              ),
              const SizedBox(height: 13),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: selected ? 43 : 0,
                height: 3,
                decoration: BoxDecoration(
                  color: _primary,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({
    required this.title,
    required this.date,
    required this.doctor,
    required this.bookingNumber,
    required this.status,
    required this.onTap,
  });

  final String title;
  final String date;
  final String doctor;
  final String bookingNumber;
  final _BookingStatusStyle status;
  final VoidCallback onTap;

  static const Color _ink = Color(0xFF243B3A);
  static const Color _muted = Color(0xFF718583);
  static const Color _primary = Color(0xFF238778);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(19),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(19),
        child: Container(
          padding: const EdgeInsets.fromLTRB(13, 13, 13, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(19),
            border: Border.all(
              color: const Color(0xFFDCEFEA),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Flexible(
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: status.background,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              status.icon,
                              size: 10,
                              color: status.foreground,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                status.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: status.foreground,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: Text(
                      title.isEmpty ? 'حجز خدمة' : title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 15,
                        height: 1.4,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (date.isNotEmpty)
                _BookingMetaRow(
                  icon: Icons.calendar_month_rounded,
                  text: date,
                ),
              if (doctor.isNotEmpty) ...[
                const SizedBox(height: 7),
                _BookingMetaRow(
                  icon: Icons.person_rounded,
                  text: doctor,
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      bookingNumber,
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.chevron_left_rounded,
                    size: 17,
                    color: _primary,
                  ),
                  const Text(
                    'التفاصيل',
                    style: TextStyle(
                      color: _primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BookingMetaRow extends StatelessWidget {
  const _BookingMetaRow({
    required this.icon,
    required this.text,
  });

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          size: 14,
          color: const Color(0xFF238778),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: Color(0xFF718583),
              fontSize: 11,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}

class _LoginPrompt extends StatelessWidget {
  const _LoginPrompt({required this.onLogin});

  final VoidCallback onLogin;

  static const Color _primary = Color(0xFF238778);
  static const Color _muted = Color(0xFF718583);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 28,
          vertical: 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: const BoxDecoration(
                color: Color(0xFFFACBEF),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.lock_person_rounded,
                color: _primary,
                size: 34,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'سجّلي الدخول لعرض حجوزاتك وإدارتها.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _muted,
                fontSize: 13,
                height: 1.7,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: 165,
              height: 43,
              child: FilledButton(
                onPressed: onLogin,
                style: FilledButton.styleFrom(
                  backgroundColor: _primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                child: const Text(
                  'تسجيل الدخول',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BookingsLoading extends StatelessWidget {
  const _BookingsLoading();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(
            color: Color(0xFF238778),
          ),
          SizedBox(height: 14),
          Text(
            'جاري تحميل حجوزاتك...',
            style: TextStyle(
              color: Color(0xFF718583),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _BookingsError extends StatelessWidget {
  const _BookingsError({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 42,
              color: Color(0xFF238778),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF243B3A),
                height: 1.6,
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('إعادة المحاولة'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF238778),
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoBookings extends StatelessWidget {
  const _NoBookings({
    required this.scope,
    required this.onRefresh,
  });

  final String scope;
  final Future<void> Function() onRefresh;

  static const Color _primary = Color(0xFF238778);
  static const Color _ink = Color(0xFF243B3A);
  static const Color _muted = Color(0xFF718583);

  @override
  Widget build(BuildContext context) {
    final isUpcoming = scope == 'upcoming';

    return RefreshIndicator(
      color: _primary,
      onRefresh: () async {
        await onRefresh();
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.20,
          ),
          Center(
            child: Container(
              width: 86,
              height: 86,
              decoration: const BoxDecoration(
                color: Color(0xFFB7FBED),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isUpcoming
                    ? Icons.event_available_rounded
                    : Icons.history_rounded,
                size: 39,
                color: _primary,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            isUpcoming
                ? 'لا توجد حجوزات قادمة'
                : 'لا توجد حجوزات سابقة',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _ink,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            isUpcoming
                ? 'ستظهر مواعيدك هنا بعد إتمام الحجز.'
                : 'ستظهر هنا الزيارات السابقة بعد تحديث بيانات الحجوزات.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _muted,
              fontSize: 12,
              height: 1.8,
            ),
          ),
          const SizedBox(height: 20),
          if (isUpcoming)
            const Center(
              child: Text(
                'يمكنك اختيار خدمة من شاشة الخدمات لبدء الحجز.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}