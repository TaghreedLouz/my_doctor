
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../getx_controller/booking_getx_controller.dart';
import '../../utils/app_colors.dart';
import '../../widget/states.dart';

class BookingDetailsScreen extends StatefulWidget {
  const BookingDetailsScreen({super.key, required this.bookingId});

  final Object bookingId;

  @override
  State<BookingDetailsScreen> createState() => _BookingDetailsScreenState();
}

class _BookingDetailsScreenState extends State<BookingDetailsScreen> {
  final BookingGetxController c = Get.find<BookingGetxController>();

  bool loading = true;
  String error = '';
  Map<String, dynamic> data = <String, dynamic>{};

  static const List<String> _weekDays = <String>[
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];

  static const List<String> _months = <String>[
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    if (loading && data.isNotEmpty) return;

    if (mounted) {
      setState(() {
        loading = true;
        error = '';
      });
    }

    final result = await c.fetchBookingDetails(widget.bookingId);
    if (!mounted) return;

    setState(() {
      data = result ?? <String, dynamic>{};
      error = result == null
          ? (c.error.value.trim().isNotEmpty
          ? c.error.value
          : 'تعذر تحميل تفاصيل الحجز. أعيدي المحاولة.')
          : '';
      loading = false;
    });
  }

  String _s(dynamic value, [String fallback = '—']) {
    if (value == null) return fallback;
    if (value is Map || value is List) return fallback;
    final text = value.toString().trim();
    return text.isEmpty ? fallback : text;
  }

  Map<String, dynamic> _map(dynamic value) {
    return value is Map
        ? Map<String, dynamic>.from(value)
        : <String, dynamic>{};
  }

  dynamic _firstValue(Iterable<dynamic> values) {
    for (final value in values) {
      if (value == null) continue;
      if (value is String && value.trim().isEmpty) continue;
      if (value is Map && value.isEmpty) continue;
      if (value is List && value.isEmpty) continue;
      return value;
    }
    return null;
  }

  // ---------- تنسيق الموعد ----------

  String _appointmentText() {
    final appointment = _firstValue(<dynamic>[
      data['starts_at'],
      data['start_at'],
      data['scheduled_at'],
      data['appointment_at'],
      data['date_time'],
      data['startsAt'],
      data['appointment'],
    ]);

    if (appointment != null) {
      final formatted = _formatDateTime(appointment);
      if (formatted.isNotEmpty) return formatted;
    }

    final date = data['date'];
    final time = data['time'];

    if (date != null && time != null) {
      final formatted =
      _formatDateTime('${date.toString()} ${time.toString()}');
      if (formatted.isNotEmpty) return formatted;
    }

    if (date != null) {
      final formatted = _formatDateTime(date);
      if (formatted.isNotEmpty) return formatted;
    }

    return 'لم يحدد الخادم موعد الحجز';
  }

  String _formatDateTime(dynamic value) {
    if (value is DateTime) {
      return _formatDateTimeObject(value, includeTime: true);
    }

    if (value is Map) {
      final map = Map<String, dynamic>.from(value);

      final direct = _firstValue(<dynamic>[
        map['starts_at'],
        map['start_at'],
        map['scheduled_at'],
        map['date_time'],
        map['datetime'],
        map['value'],
      ]);

      if (direct != null && direct != value) {
        return _formatDateTime(direct);
      }

      final date = map['date'];
      final time = map['time'];

      if (date != null && time != null) {
        return _formatDateTime(
          '${date.toString()} ${time.toString()}',
        );
      }

      if (date != null) return _formatDateTime(date);
      if (time != null) return _formatDateTime(time);

      return '';
    }

    final raw = value?.toString().trim() ?? '';
    if (raw.isEmpty) return '';

    final parsed = DateTime.tryParse(raw);

    if (parsed == null) {
      // إذا كان الخادم يعيد نصًا جاهزًا وليس تاريخًا قابلًا للتحليل،
      // نعرض النص دون محاولة تخمين قيمته.
      return raw;
    }

    final hasTime = RegExp(r'\d{1,2}:\d{2}').hasMatch(raw);

    // عرض الوقت وفق المنطقة الزمنية المحلية للجهاز.
    return _formatDateTimeObject(
      parsed.toLocal(),
      includeTime: hasTime,
    );
  }

  String _formatDateTimeObject(
      DateTime dateTime, {
        required bool includeTime,
      }) {
    final dateLabel =
        '${_weekDays[dateTime.weekday - 1]}، ${dateTime.day} '
        '${_months[dateTime.month - 1]} ${dateTime.year}';

    if (!includeTime) return dateLabel;

    final hour = dateTime.hour % 12 == 0 ? 12 : dateTime.hour % 12;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = dateTime.hour < 12 ? 'ص' : 'م';

    return '$dateLabel • $hour:$minute $period';
  }

  // ---------- استخراج مدة الخدمة ----------

  String? _durationText() {
    final service = _map(data['service']);

    final labelCandidates = <dynamic>[
      service['duration_label'],
      service['formatted_duration'],
      service['duration_text'],
      data['duration_label'],
      data['formatted_duration'],
      data['duration_text'],
    ];

    for (final candidate in labelCandidates) {
      final formatted = _formatDuration(candidate);
      if (formatted != null) return formatted;
    }

    final durationCandidates = <dynamic>[
      service['duration_minutes'],
      service['duration_in_minutes'],
      service['minutes'],
      service['duration'],
      data['duration_minutes'],
      data['duration_in_minutes'],
      data['minutes'],
      data['duration'],
    ];

    for (final candidate in durationCandidates) {
      final formatted = _formatDuration(candidate);
      if (formatted != null) return formatted;
    }

    return null;
  }

  String? _formatDuration(dynamic value) {
    if (value == null) return null;

    if (value is Map) {
      final map = Map<String, dynamic>.from(value);

      final label = _firstValue(<dynamic>[
        map['duration_label'],
        map['formatted'],
        map['label'],
        map['text'],
      ]);

      if (label != null) {
        final formattedLabel = _formatDuration(label);
        if (formattedLabel != null) return formattedLabel;
      }

      final minutes = _firstValue(<dynamic>[
        map['duration_minutes'],
        map['minutes'],
        map['duration'],
        map['value'],
      ]);

      return _formatDuration(minutes);
    }

    if (value is num) {
      if (!value.isFinite || value <= 0) return null;
      return _formatMinutes(value.round());
    }

    final text = value.toString().trim();

    if (text.isEmpty || text == '—' || text == '-') {
      return null;
    }

    final numeric = RegExp(
      r'^\s*(\d+(?:[.,]\d+)?)\s*(?:m|min|mins|minute|minutes|دقيقة|دقائق)?\s*$',
      caseSensitive: false,
    ).firstMatch(text);

    if (numeric != null) {
      final parsed = double.tryParse(
        numeric.group(1)!.replaceAll(',', '.'),
      );

      if (parsed == null || parsed <= 0 || !parsed.isFinite) {
        return null;
      }

      return _formatMinutes(parsed.round());
    }

    // إذا كانت المدة نصًا واضحًا من الخادم نحافظ عليه.
    return text;
  }

  String _formatMinutes(int minutes) {
    if (minutes < 60) return '$minutes دقيقة';

    final hours = minutes ~/ 60;
    final remainingMinutes = minutes % 60;

    if (remainingMinutes == 0) {
      return hours == 1 ? 'ساعة واحدة' : '$hours ساعات';
    }

    final hourLabel = hours == 1 ? 'ساعة واحدة' : '$hours ساعات';

    return '$hourLabel و$remainingMinutes دقيقة';
  }

  // ---------- حالة الحجز ----------

  dynamic get _currentStatusValue =>
      data['status'] ?? data['booking_status'] ?? data['status_label'];

  String _statusLabel(
      dynamic value, {
        String fallback = 'قيد المعالجة',
      }) {
    if (value is Map) {
      value = value['label'] ??
          value['title'] ??
          value['name'] ??
          value['status'] ??
          value['code'];
    }

    final text = value?.toString().trim() ?? '';

    if (text.isEmpty) return fallback;

    // إذا كانت تسمية الخادم عربية، نحافظ عليها.
    if (RegExp(r'[\u0600-\u06FF]').hasMatch(text)) {
      return text;
    }

    final lower = text.toLowerCase()
        .replaceAll('-', '_')
        .replaceAll(' ', '_');

    if (lower.contains('cancel')) return 'ملغي';
    if (lower.contains('no_show') || lower.contains('noshow')) {
      return 'لم يحضر';
    }
    if (lower.contains('expired')) return 'منتهي';
    if (lower.contains('complete') || lower == 'done') return 'مكتمل';

    if (lower.contains('in_progress') || lower.contains('serving')) {
      return 'جارٍ الآن';
    }

    if (lower.contains('arrived') ||
        lower.contains('checked_in')) {
      return 'وصل';
    }

    if (lower.contains('confirm') || lower == 'booked') {
      return 'مؤكد';
    }

    if (lower.contains('pending') || lower.contains('waiting')) {
      return 'قيد الانتظار';
    }

    return fallback;
  }

  // ترتيب المراحل المستخدم لتمييز الماضي والحاضر والمستقبل:
  // 0 انتظار، 1 مؤكد، 2 وصل، 3 جارٍ الآن، 4 مكتمل.
  int _bookingStage(dynamic value) {
    if (value is Map) {
      value = value['status'] ??
          value['code'] ??
          value['key'] ??
          value['label'];
    }

    final raw = value?.toString().trim().toLowerCase() ?? '';
    if (raw.isEmpty) return -1;

    final normalized = raw
        .replaceAll('-', '_')
        .replaceAll(' ', '_');

    if (normalized.contains('cancel') ||
        raw.contains('ملغي') ||
        raw.contains('ملغى') ||
        raw.contains('إلغاء') ||
        raw.contains('الغاء')) {
      return -1;
    }

    if (normalized.contains('no_show') || raw.contains('لم يحضر')) {
      return -1;
    }

    if (normalized.contains('complete') ||
        normalized == 'done' ||
        raw.contains('مكتمل') ||
        raw.contains('اكتمل')) {
      return 4;
    }

    if (normalized.contains('in_progress') ||
        normalized.contains('serving') ||
        raw.contains('جار') ||
        raw.contains('قيد التنفيذ')) {
      return 3;
    }

    if (normalized.contains('arrived') ||
        normalized.contains('checked_in') ||
        raw.contains('وصل') ||
        raw.contains('تم الوصول')) {
      return 2;
    }

    if (normalized.contains('confirm') ||
        normalized == 'booked' ||
        raw.contains('مؤكد') ||
        raw.contains('تأكيد')) {
      return 1;
    }

    if (normalized.contains('pending') ||
        normalized.contains('waiting') ||
        raw.contains('قيد الانتظار') ||
        raw.contains('بانتظار')) {
      return 0;
    }

    return -1;
  }

  int _timelineStage(Map<String, dynamic> event) {
    for (final value in <dynamic>[
      event['status'],
      event['status_code'],
      event['code'],
      event['key'],
      event['state'],
      event['title'],
      event['label'],
      event['status_label'],
    ]) {
      final stage = _bookingStage(value);
      if (stage >= 0) return stage;
    }

    return -1;
  }

  bool? _boolField(
      Map<String, dynamic> event,
      List<String> keys,
      ) {
    for (final key in keys) {
      if (!event.containsKey(key)) continue;

      final value = event[key];

      if (value is bool) return value;
      if (value is num) return value != 0;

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

  // 0 = مرحلة قادمة، 1 = منجزة، 2 = المرحلة الحالية.
  int _timelineState(Map<String, dynamic> event) {
    final currentStage = _bookingStage(_currentStatusValue);
    final eventStage = _timelineStage(event);

    // حالة الحجز الحالية هي المرجع.
    // لا نضع علامات إنجاز على المراحل التي لم يصل إليها الحجز.
    if (currentStage >= 0 && eventStage >= 0) {
      if (eventStage < currentStage) return 1;
      if (eventStage == currentStage) return 2;
      return 0;
    }

    final isCurrent = _boolField(
      event,
      <String>['is_current', 'current', 'is_active', 'active'],
    );

    if (isCurrent == true) return 2;

    final isCompleted = _boolField(
      event,
      <String>['completed', 'is_completed', 'done', 'is_done'],
    );

    if (isCompleted == true) return 1;

    final eventStatus = event['status'] ?? event['status_label'];

    if (eventStatus != null &&
        eventStatus.toString().trim().toLowerCase() ==
            _currentStatusValue?.toString().trim().toLowerCase()) {
      return 2;
    }

    return 0;
  }

  String _timelineTitle(Map<String, dynamic> event) {
    final value = _firstValue(<dynamic>[
      event['title'],
      event['label'],
      event['status_label'],
      event['status'],
      event['name'],
    ]);

    if (value == null) return 'تحديث حالة الحجز';

    return _statusLabel(value, fallback: value.toString());
  }

  String _timelineSubtitle(Map<String, dynamic> event) {
    final description = _firstValue(<dynamic>[
      event['description'],
      event['message'],
      event['details'],
    ]);

    final time = _firstValue(<dynamic>[
      event['occurred_at'],
      event['created_at'],
      event['updated_at'],
      event['date'],
      event['time'],
    ]);

    String descriptionText = '';

    if (description != null) {
      final rawDescription = description.toString().trim();
      final parsedDescription = DateTime.tryParse(rawDescription);

      descriptionText = parsedDescription == null
          ? rawDescription
          : _formatDateTime(parsedDescription);
    }

    final timeText = time == null ? '' : _formatDateTime(time);

    if (descriptionText.isNotEmpty && timeText.isNotEmpty) {
      if (descriptionText == timeText) return descriptionText;
      return '$descriptionText\n$timeText';
    }

    if (descriptionText.isNotEmpty) return descriptionText;

    return timeText;
  }

  List<Widget> _timelineWidgets() {
    final rawTimeline = data['timeline'];

    if (rawTimeline is! List) return <Widget>[];

    final timeline = rawTimeline
        .whereType<Map>()
        .map((event) => Map<String, dynamic>.from(event))
        .toList();

    return timeline.map((event) {
      final state = _timelineState(event);

      final IconData icon;
      final Color color;

      if (state == 1) {
        icon = Icons.check_circle_rounded;
        color = AppColors.success;
      } else if (state == 2) {
        icon = Icons.radio_button_checked_rounded;
        color = AppColors.action;
      } else {
        icon = Icons.radio_button_unchecked_rounded;
        color = AppColors.muted.withValues(alpha: .65);
      }

      final subtitle = _timelineSubtitle(event);

      return ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon, color: color),
        title: Text(
          _timelineTitle(event),
          style: TextStyle(
            color: state == 0 ? AppColors.muted : AppColors.ink,
            fontWeight: state == 2 ? FontWeight.w900 : FontWeight.w600,
          ),
        ),
        subtitle: subtitle.isEmpty
            ? null
            : Text(
          subtitle,
          style: const TextStyle(
            color: AppColors.muted,
            height: 1.4,
          ),
        ),
      );
    }).toList();
  }

  Color _statusColor() {
    final value = _currentStatusValue?.toString().toLowerCase() ?? '';

    if (value.contains('cancel') ||
        value.contains('ملغي') ||
        value.contains('ملغى')) {
      return AppColors.danger;
    }

    if (value.contains('complete') || value.contains('مكتمل')) {
      return AppColors.success;
    }

    if (value.contains('pending') ||
        value.contains('waiting') ||
        value.contains('انتظار')) {
      return AppColors.gold;
    }

    return AppColors.action;
  }

  // ---------- إجراءات الحجز ----------

  Future<void> _cancel() async {
    final reason = TextEditingController();

    final accepted = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إلغاء الحجز'),
        content: TextField(
          controller: reason,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'سبب الإلغاء (اختياري)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('رجوع'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('تأكيد الإلغاء'),
          ),
        ],
      ),
    );

    if (accepted == true &&
        await c.cancelBooking(widget.bookingId, reason: reason.text)) {
      await load();
    }

    reason.dispose();
  }

  Future<void> _review() async {
    var rating = 5;
    final comment = TextEditingController();

    final accepted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('تقييم الزيارة'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                alignment: WrapAlignment.center,
                children: List.generate(
                  5,
                      (i) => IconButton(
                    onPressed: () => setDialog(() => rating = i + 1),
                    icon: Icon(
                      i < rating
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: AppColors.gold,
                      size: 30,
                    ),
                  ),
                ),
              ),
              TextField(
                controller: comment,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'اكتبي رأيك (اختياري)',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('إرسال التقييم'),
            ),
          ],
        ),
      ),
    );

    if (accepted == true &&
        await c.submitReview(
          widget.bookingId,
          rating: rating,
          comment: comment.text,
        )) {
      await load();
    }

    comment.dispose();
  }

  Future<void> _reschedule() async {
    final service = _map(data['service']);
    final serviceId = data['service_id'] ?? service['id'];

    if (serviceId == null) {
      Get.snackbar(
        'تعذر تغيير الموعد',
        'لم يرجع الخادم معرّف الخدمة في تفاصيل الحجز.',
      );
      return;
    }

    c.selectedStaffId.value = null;
    await c.fetchDays(serviceId);

    if (!mounted) return;

    if (c.days.isEmpty) {
      Get.snackbar(
        'لا توجد مواعيد',
        c.error.value.isEmpty
            ? 'لم يرجع الخادم مواعيد متاحة لتغيير الحجز.'
            : c.error.value,
      );
      return;
    }

    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => _ReschedulePicker(controller: c),
    );

    if (selected != null) {
      final ok = await c.rescheduleBooking(
        widget.bookingId,
        startsAt: selected,
        staffId: c.selectedStaffId.value,
      );

      if (ok) await load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = _map(data['service']);
    final staff = _map(data['staff']);
    final timelineWidgets = _timelineWidgets();
    final statusColor = _statusColor();

    return Scaffold(
      appBar: AppBar(
        title: const Text('تفاصيل الحجز'),
        actions: [
          IconButton(
            onPressed: loading ? null : load,
            tooltip: 'تحديث التفاصيل',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: loading
          ? const LoadingState(label: 'جاري تحميل تفاصيل الحجز...')
          : error.isNotEmpty
          ? ErrorState(message: error, onRetry: load)
          : RefreshIndicator(
        onRefresh: load,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: AppColors.primaryDark,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'رقم الحجز',
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _s(data['number'] ?? data['code'] ?? data['id']),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: .20),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: statusColor.withValues(alpha: .45),
                      ),
                    ),
                    child: Text(
                      _statusLabel(_currentStatusValue),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _detail(
              'الخدمة',
              _s(service['name'] ?? data['service_name']),
            ),
            _detail(
              'المختص',
              _s(
                staff['name'] ?? data['staff_name'],
                'أي مختص متاح',
              ),
            ),
            _detail('الموعد', _appointmentText()),
            _detail(
              'المدة',
              _durationText() ?? 'المدة غير متاحة من الخادم',
            ),
            _detail(
              'السعر',
              _s(
                data['formatted_price'] ??
                    data['total'] ??
                    data['price'],
              ),
            ),
            _detail(
              'الملاحظات',
              _s(data['notes'], 'لا توجد ملاحظات'),
            ),
            if (data['code'] != null)
              _detail('رمز الوصول', _s(data['code'])),
            if (data['qr'] != null) ...[
              const SizedBox(height: 12),
              _qrImageIfSupported(data['qr']),
            ],
            if (timelineWidgets.isNotEmpty) ...[
              const SizedBox(height: 18),
              const Text(
                'مراحل الحجز',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              ...timelineWidgets,
            ],
            if (data['can_reschedule'] == true)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: OutlinedButton.icon(
                  onPressed: _reschedule,
                  icon: const Icon(Icons.event_repeat_rounded),
                  label: const Text('تغيير الموعد'),
                ),
              ),
            if (data['can_cancel'] == true)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                  ),
                  onPressed: _cancel,
                  icon: const Icon(Icons.event_busy_rounded),
                  label: const Text('إلغاء الحجز'),
                ),
              ),
            if (data['can_review'] == true)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: FilledButton.icon(
                  onPressed: _review,
                  icon: const Icon(Icons.star_outline_rounded),
                  label: const Text('تقييم الزيارة'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _qrImageIfSupported(dynamic value) {
    // لا نعرض رمز QR وهميًا؛ نعرض صورة فعلية فقط إذا أعادها الخادم.
    dynamic source = value;

    if (value is Map) {
      source = value['image_url'] ??
          value['url'] ??
          value['data_url'] ??
          value['image'] ??
          value['data'];
    }

    if (source is! String || source.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    final qr = source.trim();
    Widget? image;

    if (qr.startsWith('https://') || qr.startsWith('http://')) {
      image = Image.network(
        qr,
        width: 180,
        height: 180,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
      );
    } else {
      final match = RegExp(
        r'^data:image/(?:png|jpeg|jpg|webp);base64,(.+)$',
        caseSensitive: false,
        dotAll: true,
      ).firstMatch(qr);

      if (match != null) {
        try {
          image = Image.memory(
            base64Decode(match.group(1)!),
            width: 180,
            height: 180,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          );
        } on FormatException {
          return const SizedBox.shrink();
        }
      }
    }

    if (image == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          image,
          const SizedBox(height: 8),
          const Text(
            'رمز QR لتسجيل الوصول',
            style: TextStyle(
              color: AppColors.muted,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _detail(String title, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.start,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            title,
            style: const TextStyle(color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _ReschedulePicker extends StatelessWidget {
  const _ReschedulePicker({required this.controller});

  final BookingGetxController controller;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Obx(
              () => SizedBox(
            height: MediaQuery.of(context).size.height * .65,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'اختاري الموعد الجديد',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 12),
                if (controller.loadingDays.value && controller.days.isEmpty)
                  const Expanded(child: LoadingState())
                else
                  Expanded(
                    child: ListView(
                      children: controller.days.map((day) {
                        final date = '${day.raw['date'] ?? ''}';
                        final count =
                            int.tryParse('${day.raw['slots_count'] ?? 0}') ??
                                0;

                        return ListTile(
                          title: Text('${day.raw['label'] ?? date}'),
                          subtitle: Text('$count مواعيد متاحة'),
                          enabled: count > 0,
                          onTap: count > 0
                              ? () => controller.fetchSlots(date)
                              : null,
                          trailing: controller.selectedDay.value == date
                              ? const Icon(
                            Icons.check_circle,
                            color: AppColors.primary,
                          )
                              : const Icon(Icons.chevron_left),
                        );
                      }).toList(),
                    ),
                  ),
                const Text(
                  'الأوقات المتاحة',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 100,
                  child: controller.loadingSlots.value
                      ? const Center(child: CircularProgressIndicator())
                      : ListView(
                    scrollDirection: Axis.horizontal,
                    children: controller.slots.map((slot) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ActionChip(
                          label: Text(
                            '${slot.raw['time'] ?? slot.name}',
                          ),
                          onPressed: () {
                            final startsAt = slot.raw['starts_at'];
                            if (startsAt != null) {
                              Navigator.pop(context, '$startsAt');
                            }
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
