import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../models/api_item.dart';
import '../../getx_controller/booking_getx_controller.dart';
import '../../getx_controller/home_getx_controller.dart';
import '../../getx_controller/catalog_getx_controller.dart';
import '../../preferences/user_getstorage.dart';
import '../../utils/app_colors.dart';
import '../../widget/states.dart';
import '../auth/login_screen.dart';
import '../bottom_nav_bar/main_screen.dart';
import 'waitlist_screen.dart';

class BookingScreen extends StatefulWidget {
  const BookingScreen({super.key, required this.service});
  final ApiItem service;
  @override State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  final notes = TextEditingController();
  final coupon = TextEditingController();
  final Map<String, TextEditingController> intakeControllers = {};
  List<Map<String, dynamic>> _intakeFields() {
    final home = Get.find<HomeGetxController>().place;
    dynamic booking = home['booking'];
    if (booking is! Map && home['data'] is Map) booking = (home['data'] as Map)['booking'];
    final fields = booking is Map ? booking['intake_fields'] : null;
    return fields is List ? fields.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : <Map<String, dynamic>>[];
  }
  @override
  void initState() {
    super.initState();
    final c = Get.find<BookingGetxController>();
    final home = Get.find<HomeGetxController>();
    if (home.place.isEmpty) home.fetchHome();
    Get.find<CatalogGetxController>().fetchDoctors(serviceId: widget.service.id);
    if ('${c.selectedServiceId.value}' != '${widget.service.id}' || c.days.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) c.fetchDays(widget.service.id); });
    }
  }
  @override void dispose() { notes.dispose(); coupon.dispose(); for (final controller in intakeControllers.values) { controller.dispose(); } super.dispose(); }

  Future<void> _confirm() async {
    final c = Get.find<BookingGetxController>();
    if (c.selectedServiceId.value == null || c.selectedSlot.value?.raw['starts_at'] == null) {
      Get.snackbar('اختاري الموعد', 'اختاري يومًا ووقتًا متاحًا قبل متابعة الحجز.');
      return;
    }
    final fields = _intakeFields();
    for (final field in fields) {
      final key = '${field['key'] ?? field['name'] ?? field['id'] ?? ''}';
      final isRequired = field['required'] == true || field['is_required'] == true;
      if (isRequired && (intakeControllers[key]?.text.trim().isEmpty ?? true)) {
        Get.snackbar('بيانات مطلوبة', 'يرجى تعبئة ${field['label'] ?? field['name'] ?? 'البيانات المطلوبة'}');
        return;
      }
    }
    final answers = <String, dynamic>{};
    for (final field in fields) {
      final key = '${field['key'] ?? field['name'] ?? field['id'] ?? ''}';
      if (key.isNotEmpty) answers[key] = intakeControllers[key]?.text.trim() ?? '';
    }
    Future<void> submitAfterAuth() async {
      final ok = await c.createBooking(notes: notes.text, couponCode: coupon.text.trim().isEmpty ? null : coupon.text.trim(), answers: answers);
      if (ok && mounted) Get.offAll(() => const MainScreen(initialIndex: 2));
    }
    if (!UserGetStorage().isLoggedIn) {
      Get.to(() => LoginScreen(onAuthenticated: submitAfterAuth));
      return;
    }
    await submitAfterAuth();
  }

  Future<void> _checkCoupon() async {
    final c = Get.find<BookingGetxController>();
    if (coupon.text.trim().isEmpty) { Get.snackbar('كود الخصم', 'أدخلي الكود أولًا.'); return; }
    if (!UserGetStorage().isLoggedIn) {
      Get.to(() => LoginScreen(onAuthenticated: () async { await c.checkCoupon(coupon.text); }));
      return;
    }
    await c.checkCoupon(coupon.text);
  }

  @override
  Widget build(BuildContext context) {
    final c = Get.find<BookingGetxController>();
    return Scaffold(
      appBar: AppBar(title: const Text('حجز موعد')),
      body: Obx(() => RefreshIndicator(
        onRefresh: () => c.fetchDays(widget.service.id),
        child: ListView(padding: const EdgeInsets.fromLTRB(18, 12, 18, 28), children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: AppColors.line), boxShadow: [BoxShadow(color: AppColors.primaryDark.withValues(alpha: .06), blurRadius: 18, offset: const Offset(0, 6))]),
            child: Row(children: [
              ClipRRect(borderRadius: BorderRadius.circular(15), child: SizedBox(width: 78, height: 78, child: widget.service.image.isEmpty
                ? Container(color: AppColors.palePink, child: const Icon(Icons.medical_services_outlined, size: 32, color: AppColors.primary))
                : Image.network(widget.service.image, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: AppColors.palePink, child: const Icon(Icons.medical_services_outlined, color: AppColors.primary))))),
              const SizedBox(width: 13),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(widget.service.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: AppColors.ink)),
                if (widget.service.subtitle.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(widget.service.subtitle, style: const TextStyle(color: AppColors.muted))),
                if (widget.service.price.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(widget.service.price, style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.primary))),
              ])),
            ]),
          ),
          const SizedBox(height: 24),
          const _SectionTitle(title: 'اختاري اليوم', subtitle: 'المواعيد المتاحة حسب جدول المنشأة'),
          const SizedBox(height: 12),
          if (c.loadingDays.value && c.days.isEmpty) const LoadingState(label: 'جاري تحميل المواعيد المتاحة...')
          else if (c.days.isEmpty) _InlineError(message: c.error.value.isEmpty ? 'لا توجد أيام متاحة حاليًا.' : c.error.value, onRetry: () => c.fetchDays(widget.service.id))
          else Wrap(spacing: 9, runSpacing: 9, children: c.days.map((d) {
            final date = '${d.raw['date'] ?? ''}';
            final slotsCount = int.tryParse('${d.raw['slots_count'] ?? 0}') ?? 0;
            final selected = c.selectedDay.value == date;
            return ChoiceChip(
              label: Column(mainAxisSize: MainAxisSize.min, children: [Text('${d.raw['label'] ?? date}', style: const TextStyle(fontWeight: FontWeight.w800)), Text(slotsCount > 0 ? '$slotsCount مواعيد' : 'مكتمل', style: const TextStyle(fontSize: 10))]),
              selected: selected, onSelected: (_) => c.fetchSlots(date),
              selectedColor: AppColors.primary, backgroundColor: Colors.white,
              labelStyle: TextStyle(color: selected ? Colors.white : AppColors.ink), side: BorderSide(color: selected ? AppColors.primary : AppColors.line),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            );
          }).toList()),
          const SizedBox(height: 22),
          const _SectionTitle(title: 'اختاري الطبيب', subtitle: 'يمكنك اختيار طبيب محدد أو ترك الاختيار للفريق المتاح'),
          const SizedBox(height: 10),
          Builder(builder: (context) {
            final catalog = Get.find<CatalogGetxController>();
            return Obx(() {
              final doctors = catalog.doctors;
              final selected = c.selectedStaffId.value;
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Wrap(spacing: 8, runSpacing: 8, children: [
                  ChoiceChip(
                    label: const Text('أي طبيب متاح'),
                    selected: selected == null,
                    onSelected: (_) {
                      c.selectedStaffId.value = null;
                      if (c.selectedDay.value.isNotEmpty) c.fetchSlots(c.selectedDay.value);
                    },
                    selectedColor: AppColors.primary,
                    labelStyle: TextStyle(color: selected == null ? Colors.white : AppColors.ink, fontWeight: FontWeight.w700),
                    side: BorderSide(color: selected == null ? AppColors.primary : AppColors.line),
                  ),
                  ...doctors.map((doctor) => ChoiceChip(
                    avatar: doctor.image.isEmpty
                        ? const Icon(Icons.person_outline_rounded, size: 18)
                        : CircleAvatar(backgroundImage: NetworkImage(doctor.image)),
                    label: Text(doctor.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                    selected: '${selected ?? ''}' == '${doctor.id ?? ''}' && selected != null,
                    onSelected: doctor.id == null ? null : (_) {
                      c.selectedStaffId.value = doctor.id;
                      if (c.selectedDay.value.isNotEmpty) c.fetchSlots(c.selectedDay.value);
                    },
                    selectedColor: AppColors.primary,
                    labelStyle: TextStyle(
                      color: selected != null && '$selected' == '${doctor.id}' ? Colors.white : AppColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                    side: BorderSide(color: selected != null && '$selected' == '${doctor.id}' ? AppColors.primary : AppColors.line),
                  )),
                ]),
                if (catalog.loadingDoctors.value)
                  const Padding(padding: EdgeInsets.only(top: 7), child: LinearProgressIndicator(minHeight: 2)),
                if (catalog.doctorsError.isNotEmpty && doctors.isEmpty)
                  Padding(padding: const EdgeInsets.only(top: 7), child: Text('تعذر تحميل قائمة الأطباء: ${catalog.doctorsError.value}', style: const TextStyle(color: AppColors.muted, fontSize: 12))),
              ]);
            });
          }),
          const SizedBox(height: 24),
          const _SectionTitle(title: 'اختاري الوقت', subtitle: 'الأوقات تتحدث تلقائيًا عند تغيير الطبيب أو اليوم'),
          const SizedBox(height: 12),
          if (c.loadingSlots.value) const LinearProgressIndicator(minHeight: 3)
          else if (c.selectedDay.value.isEmpty) const Text('اختاري يومًا أولًا لعرض الأوقات.', style: TextStyle(color: AppColors.muted))
          else if (c.slots.isEmpty) Text(c.error.value.isNotEmpty ? c.error.value : 'لا توجد أوقات متاحة لهذا اليوم.', style: const TextStyle(color: AppColors.muted))
          else Wrap(spacing: 9, runSpacing: 9, children: c.slots.map((slot) {
            final startsAt = '${slot.raw['starts_at'] ?? ''}';
            final selected = c.selectedSlot.value?.raw['starts_at'] == slot.raw['starts_at'];
            final label = '${slot.raw['time'] ?? slot.raw['label'] ?? slot.name}';
            return ChoiceChip(label: Text(label), selected: selected,
              onSelected: startsAt.isEmpty ? null : (_) => c.selectedSlot.value = slot,
              selectedColor: AppColors.primary, backgroundColor: Colors.white,
              labelStyle: TextStyle(color: selected ? Colors.white : AppColors.ink, fontWeight: FontWeight.w700),
              side: BorderSide(color: selected ? AppColors.primary : AppColors.line));
          }).toList()),
          if (c.slotAlternatives.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Text('هذه الأوقات البديلة التي اقترحها الخادم', textAlign: TextAlign.right,
              style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: c.slotAlternatives.map((alternative) {
              final startsAt = '${alternative.raw['starts_at'] ?? ''}';
              final selected = c.selectedSlot.value?.raw['starts_at'] == alternative.raw['starts_at'];
              final label = '${alternative.raw['time'] ?? alternative.raw['label'] ?? alternative.name}';
              return ChoiceChip(
                label: Text(label), selected: selected,
                onSelected: startsAt.isEmpty ? null : (_) {
                  final day = alternative.raw['date'];
                  if (day != null && '$day'.isNotEmpty) c.selectedDay.value = '$day';
                  final staffId = alternative.raw['staff_id'];
                  if (staffId != null) c.selectedStaffId.value = staffId;
                  c.selectedSlot.value = alternative;
                  c.slotAlternatives.clear();
                },
                selectedColor: AppColors.mint,
                labelStyle: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w700),
                side: BorderSide(color: selected ? AppColors.action : AppColors.line),
              );
            }).toList()),
          ],
          if (c.selectedDay.value.isNotEmpty && c.slots.isEmpty && !c.loadingSlots.value) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(onPressed: () => Get.to(() => WaitlistScreen(service: widget.service, date: c.selectedDay.value)), icon: const Icon(Icons.notifications_active_outlined), label: const Text('انضمي لقائمة الانتظار إذا توفر موعد')),
          ],
          ..._intakeFields().map((field) {
            final key = '${field['key'] ?? field['name'] ?? field['id'] ?? ''}';
            if (key.isEmpty) return const SizedBox.shrink();
            intakeControllers.putIfAbsent(key, () => TextEditingController());
            final label = '${field['label'] ?? field['title'] ?? field['name'] ?? 'معلومة إضافية'}';
            final isRequired = field['required'] == true || field['is_required'] == true;
            return Padding(padding: const EdgeInsets.only(top: 12), child: TextField(controller: intakeControllers[key], decoration: InputDecoration(labelText: isRequired ? '$label *' : label, hintText: '${field['hint'] ?? ''}'), maxLines: field['type'] == 'textarea' ? 3 : 1, keyboardType: field['type'] == 'number' ? TextInputType.number : TextInputType.text));
          }),
          const SizedBox(height: 22),
          const _SectionTitle(title: 'ملاحظات للعيادة', subtitle: 'اختياري'),
          const SizedBox(height: 10),
          TextField(controller: notes, maxLines: 3, decoration: const InputDecoration(hintText: 'اكتبي ملاحظة تساعد الطبيب على الاستعداد للزيارة', prefixIcon: Icon(Icons.notes_rounded), alignLabelWithHint: true)),
          const SizedBox(height: 14),
          TextField(controller: coupon, onChanged: (_) { c.couponResult.value = null; setState(() {}); }, decoration: InputDecoration(labelText: 'كود الخصم (اختياري)', prefixIcon: const Icon(Icons.local_offer_outlined), suffixIcon: IconButton(tooltip: 'التحقق من الكود', onPressed: c.submitting.value ? null : _checkCoupon, icon: const Icon(Icons.verified_outlined)))),
          if (c.couponResult.value != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(color: AppColors.successSoft, borderRadius: BorderRadius.circular(15), border: Border.all(color: AppColors.line)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Row(children: [Icon(Icons.verified_rounded, color: AppColors.success, size: 18), SizedBox(width: 7), Text('تم التحقق من الكوبون', style: TextStyle(color: AppColors.success, fontWeight: FontWeight.w900))]),
                if (c.couponResult.value!['discount_label'] != null || c.couponResult.value!['discount'] != null)
                  Padding(padding: const EdgeInsets.only(top: 5), child: Text('الخصم: ${c.couponResult.value!['discount_label'] ?? c.couponResult.value!['discount']}', style: const TextStyle(color: AppColors.ink))),
                if (c.couponResult.value!['final_price'] != null || c.couponResult.value!['discounted_price'] != null)
                  Padding(padding: const EdgeInsets.only(top: 3), child: Text('الإجمالي بعد الخصم: ${c.couponResult.value!['final_price'] ?? c.couponResult.value!['discounted_price']}', style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w800))),
              ]),
            ),
          ],
          const SizedBox(height: 20),
          if (c.bookingError.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(c.bookingError.value, style: const TextStyle(color: AppColors.danger))),
          FilledButton.icon(onPressed: c.submitting.value || c.loadingSlots.value || c.loadingDays.value ? null : _confirm,
            icon: c.submitting.value ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.calendar_month_rounded),
            label: Text(UserGetStorage().isLoggedIn ? 'تأكيد الحجز' : 'تسجيل الدخول ومتابعة الحجز')),
          const SizedBox(height: 8),
          const Text('لن يتم تأكيد الموعد إلا بعد قبول الطلب من الخادم.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, fontSize: 11)),
        ]),
      )),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.subtitle});
  final String title, subtitle;
  @override Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.ink)), const SizedBox(height: 3), Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.muted))]);
}
class _InlineError extends StatelessWidget {
  const _InlineError({required this.message, required this.onRetry});
  final String message; final VoidCallback onRetry;
  @override Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.line)), child: Column(children: [Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)), const SizedBox(height: 10), OutlinedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: const Text('إعادة تحميل المواعيد'))]));
}
