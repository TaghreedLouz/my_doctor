import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../getx_controller/booking_getx_controller.dart';
import '../../models/api_item.dart';
import '../../preferences/user_getstorage.dart';
import '../../utils/app_colors.dart';
import '../../widget/states.dart';
import '../auth/login_screen.dart';
import 'booking_details_screen.dart';

class WaitlistScreen extends StatefulWidget {
  const WaitlistScreen({super.key, required this.service, required this.date});
  final ApiItem service;
  final String date;
  @override State<WaitlistScreen> createState() => _WaitlistScreenState();
}
class _WaitlistScreenState extends State<WaitlistScreen> {
  static const Color _waitBg = AppColors.background;
  static const Color _waitPink = AppColors.peach;
  static const Color _waitBurgundy = AppColors.action;
  static const Color _waitLine = AppColors.line;
  final c = Get.find<BookingGetxController>();
  final notes = TextEditingController();
  TimeOfDay from = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay to = const TimeOfDay(hour: 17, minute: 0);
  bool sending = false;
  @override void initState() { super.initState(); if (UserGetStorage().isLoggedIn) c.fetchWaitlist(); }
  @override void dispose() { notes.dispose(); super.dispose(); }
  String _time(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  Future<void> _join() async {
    if (from.hour * 60 + from.minute >= to.hour * 60 + to.minute) { Get.snackbar('الفترة غير صحيحة', 'اختاري وقت نهاية بعد وقت البداية.'); return; }
    Future<void> submit() async {
      if (!mounted) return;
      setState(() => sending = true);
      final ok = await c.joinWaitlist(date: widget.date, fromTime: _time(from), toTime: _time(to), notes: notes.text);
      if (mounted) setState(() => sending = false);
      if (ok) await c.fetchWaitlist();
    }
    if (!UserGetStorage().isLoggedIn) { Get.to(() => LoginScreen(onAuthenticated: submit)); return; }
    await submit();
  }
  Future<void> _leave(Object id) async {
    final accepted = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('إلغاء طلب الانتظار'),
      content: const Text('هل تريدين مغادرة قائمة الانتظار لهذا الطلب؟'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('العودة')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('تأكيد الإلغاء')),
      ],
    ));
    if (accepted == true && mounted) await c.leaveWaitlist(id);
  }

  Future<void> _chooseTime(bool start) async {
    final picked = await showTimePicker(context: context, initialTime: start ? from : to);
    if (picked != null && mounted) setState(() { if (start) { from = picked; } else { to = picked; } });
  }
  Future<void> _showDetails(Object id) async {
    final details = await c.fetchWaitlistDetails(id);
    if (!mounted || details == null) return;
    final offer = details['offer'] is Map ? Map<String, dynamic>.from(details['offer']) : <String, dynamic>{};
    showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('تفاصيل طلب الانتظار'),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('الحالة: ${details['status_label'] ?? details['status'] ?? '—'}'),
        if (offer['time'] != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text('الوقت المعروض: ${offer['time']}')),
        if (offer['seconds_left'] != null) Padding(padding: const EdgeInsets.only(top: 8), child: _CountdownSeconds(seconds: int.tryParse('${offer['seconds_left']}') ?? 0)),
        if (details['notes'] != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text('ملاحظات: ${details['notes']}')),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق'))],
    ));
  }
  @override Widget build(BuildContext context) => Scaffold(backgroundColor: _waitBg, appBar: AppBar(backgroundColor: _waitBg, title: const Text('قائمة الانتظار'), leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: Get.back), actions: [IconButton(onPressed: c.fetchWaitlist, icon: const Icon(Icons.refresh_rounded))]), body: ListView(padding: const EdgeInsets.fromLTRB(18, 12, 18, 24), children: [
    Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: _waitLine), boxShadow: [BoxShadow(color: _waitBurgundy.withValues(alpha: .06), blurRadius: 18, offset: const Offset(0, 5))]), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(widget.service.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: _waitBurgundy)), const SizedBox(height: 4), Text('اليوم: ${widget.date}', style: const TextStyle(color: AppColors.muted)), const SizedBox(height: 16),
      const Text('الفترة المناسبة لك', style: TextStyle(fontWeight: FontWeight.w800)), const SizedBox(height: 10),
      Row(children: [Expanded(child: OutlinedButton.icon(onPressed: () => _chooseTime(true), icon: const Icon(Icons.access_time), label: Text('من ${_time(from)}'))), const SizedBox(width: 10), Expanded(child: OutlinedButton.icon(onPressed: () => _chooseTime(false), icon: const Icon(Icons.access_time_filled), label: Text('إلى ${_time(to)}')))]), const SizedBox(height: 12),
      TextField(controller: notes, maxLines: 2, decoration: const InputDecoration(labelText: 'ملاحظات (اختياري)')), const SizedBox(height: 16),
      FilledButton(style: FilledButton.styleFrom(backgroundColor: _waitBurgundy, minimumSize: const Size.fromHeight(50)), onPressed: sending ? null : _join, child: Text(sending ? 'جارٍ إرسال الطلب...' : 'انضمي للقائمة')),
    ])),
    const SizedBox(height: 24), const Text('طلبات الانتظار النشطة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: _waitBurgundy)), const SizedBox(height: 10),
    Obx(() {
      if (c.waitlistLoading.value && c.waitlist.isEmpty) return const LoadingState(label: 'جارٍ تحميل طلبات الانتظار...');
      if (c.waitlistError.isNotEmpty && c.waitlist.isEmpty) return ErrorState(message: c.waitlistError.value, onRetry: () => c.fetchWaitlist());
      if (c.waitlist.isEmpty) return const Padding(padding: EdgeInsets.all(16), child: Text('لا توجد طلبات انتظار نشطة.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)));
      return Column(children: c.waitlist.map((item) {
        final status = '${item.raw['status'] ?? ''}'; final id = item.raw['id']; final offer = item.raw['offer'] is Map ? Map<String, dynamic>.from(item.raw['offer']) : <String, dynamic>{};
        return Container(margin: const EdgeInsets.only(bottom: 9), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: _waitLine)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${item.raw['service_name'] ?? item.name}', style: const TextStyle(fontWeight: FontWeight.w800)), const SizedBox(height: 4), Text('الحالة: ${item.raw['status_label'] ?? status}', style: const TextStyle(color: AppColors.muted)),
          if (id != null) Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: () => _showDetails(id), child: const Text('تفاصيل الطلب'))),
          if (status == 'offered') ...[const SizedBox(height: 5), Text('الوقت المعروض: ${offer['time'] ?? 'تحققي من التفاصيل'}', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)), if (offer['seconds_left'] != null) Padding(padding: const EdgeInsets.only(top: 5), child: _CountdownSeconds(seconds: int.tryParse('${offer['seconds_left']}') ?? 0)), const SizedBox(height: 8), FilledButton(
            onPressed: id == null ? null : () async {
              final ok = await c.claimWaitlist(id);
              if (!ok || !mounted) return;
              final claimed = c.lastClaimedBooking.value;
              final bookingId = claimed?['id'] ?? claimed?['booking_id'];
              if (bookingId != null) {
                Get.to(
                      () => BookingDetailsScreen(bookingId: bookingId),
                  transition: Transition.rightToLeft,
                );
              } else {
                Get.snackbar(
                  'تم إرسال الطلب',
                  'تم قبول طلب حجز الوقت المعروض. افتحي حجوزاتك للتأكد من حالة الحجز.',
                );
              }
            },
            child: const Text('حجز الوقت المعروض'),
          )],
          if (status == 'waiting' && id != null) Align(alignment: Alignment.centerLeft, child: TextButton.icon(onPressed: () => _leave(id), icon: const Icon(Icons.close_rounded), label: const Text('إلغاء طلب الانتظار'))),
        ]));
      }).toList());
    }),
  ]));
}


class _CountdownSeconds extends StatefulWidget {
  const _CountdownSeconds({required this.seconds});
  final int seconds;

  @override
  State<_CountdownSeconds> createState() => _CountdownSecondsState();
}

class _CountdownSecondsState extends State<_CountdownSeconds> {
  Timer? timer;
  late int remaining = widget.seconds < 0 ? 0 : widget.seconds;

  @override
  void initState() {
    super.initState();
    if (remaining > 0) {
      timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() => remaining = remaining > 0 ? remaining - 1 : 0);
        if (remaining == 0) timer?.cancel();
      });
    }
  }

  @override
  void didUpdateWidget(covariant _CountdownSeconds oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.seconds != widget.seconds) {
      timer?.cancel();
      remaining = widget.seconds < 0 ? 0 : widget.seconds;
      if (remaining > 0) {
        timer = Timer.periodic(const Duration(seconds: 1), (_) {
          if (!mounted) return;
          setState(() => remaining = remaining > 0 ? remaining - 1 : 0);
          if (remaining == 0) timer?.cancel();
        });
      }
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Text(
    remaining > 0 ? 'الوقت المتبقي للعرض: $remaining ثانية' : 'انتهى وقت العرض؛ حدّثي حالة الطلب.',
    style: TextStyle(color: remaining > 0 ? AppColors.action : AppColors.danger, fontSize: 12, fontWeight: FontWeight.w700),
  );
}
