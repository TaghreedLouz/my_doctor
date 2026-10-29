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
import 'booking_details_screen.dart';
import 'waitlist_screen.dart';

class BookingScreen extends StatefulWidget {
  const BookingScreen({super.key, required this.service});
  final ApiItem service;
  @override State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  final notes = TextEditingController();
  final coupon = TextEditingController();
  final ageController = TextEditingController();
  String paymentMethod = 'cash';
  @override
  void initState() {
    super.initState();
    final c = Get.find<BookingGetxController>();
    final home = Get.find<HomeGetxController>();
    if (home.place.isEmpty) home.fetchHome();
    Get.find<CatalogGetxController>().fetchDoctors(serviceId: widget.service.id);
    // Always refresh the availability when opening the booking flow. This
    // prevents a stale day/slot from a previous visit from being submitted.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) c.fetchDays(widget.service.id);
    });
  }
  @override
  void dispose() {
    notes.dispose();
    coupon.dispose();
    ageController.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final c = Get.find<BookingGetxController>();
    if (c.selectedServiceId.value == null || c.selectedSlot.value?.raw['starts_at'] == null) {
      Get.snackbar('اختاري الموعد', 'اختاري يومًا ووقتًا متاحًا قبل متابعة الحجز.');
      return;
    }
    // العمر حقل ظاهر ضمن نموذج الحجز، ويرسل ضمن answers حسب متطلبات الـ API.
    final parsedAge = int.tryParse(ageController.text.trim());
    if (parsedAge == null || parsedAge < 1 || parsedAge > 120) {
      Get.snackbar('العمر مطلوب', 'أدخلي عمرًا صحيحًا من 1 إلى 120 سنة.');
      return;
    }
    final answers = <String, dynamic>{'age': parsedAge};
    Future<void> submitAfterAuth() async {
      final ok = await c.createBooking(
        notes: notes.text,
        couponCode: coupon.text.trim().isEmpty ? null : coupon.text.trim(),
        answers: answers,
        paymentMethod: paymentMethod,
      );
      if (ok && mounted) {
        final created = c.lastCreatedBooking.value;
        final bookingId = created?['id'] ?? created?['booking_id'];
        if (bookingId != null) {
          // Continue the actual flow: show the server-confirmed booking details
          // and QR/code rather than redirecting to a generic navigation tab.
          Get.off(() => BookingDetailsScreen(bookingId: bookingId),
              transition: Transition.rightToLeft);
        } else {
          Get.snackbar('تم الحجز', 'تم تأكيد الحجز، لكن لم يرجع الخادم رقم الحجز لعرض تفاصيله.');
        }
      }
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
    return Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: const Text('حجز موعد'),
            leading: IconButton(
              tooltip: 'رجوع',
              onPressed: Get.back,
              icon: const Icon(Icons.arrow_back_ios_new_rounded),
            ),
            actions: [
              IconButton(
                tooltip: 'تحديث المواعيد',
                onPressed: () => c.fetchDays(widget.service.id),
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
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
              else SizedBox(
                  height: 92,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: c.days.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 9),
                    itemBuilder: (context, index) {
                      final d = c.days[index];
                      final date = '${d.raw['date'] ?? ''}';
                      final slotsCount = int.tryParse('${d.raw['slots_count'] ?? 0}') ?? 0;
                      final selected = c.selectedDay.value == date;
                      final label = '${d.raw['label'] ?? date}';
                      return SizedBox(
                        width: 82,
                        child: Material(
                          color: selected ? AppColors.action : Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: date.isEmpty ? null : () => c.fetchSlots(date),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 10),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: selected ? AppColors.action : AppColors.line),
                                boxShadow: selected ? [
                                  BoxShadow(color: AppColors.action.withValues(alpha: .16), blurRadius: 12, offset: const Offset(0, 5))
                                ] : null,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.calendar_today_rounded, size: 16,
                                      color: selected ? Colors.white : AppColors.action),
                                  const SizedBox(height: 5),
                                  Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900,
                                          color: selected ? Colors.white : AppColors.ink)),
                                  const SizedBox(height: 3),
                                  Text(slotsCount > 0 ? '$slotsCount أوقات' : 'لا توجد أوقات',
                                      maxLines: 1, style: TextStyle(fontSize: 9,
                                          color: selected ? Colors.white.withValues(alpha: .9) : AppColors.muted)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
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
              else if (c.slots.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(18, 24, 18, 22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 68, height: 68,
                          decoration: const BoxDecoration(color: AppColors.peach, shape: BoxShape.circle),
                          child: const Icon(Icons.event_busy_rounded, color: AppColors.action, size: 32),
                        ),
                        const SizedBox(height: 12),
                        const Text('لا توجد أوقات متاحة في هذا اليوم',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: AppColors.ink)),
                        const SizedBox(height: 6),
                        Text(c.error.value.isNotEmpty ? c.error.value : 'اختاري يومًا آخر أو انضمي لقائمة الانتظار.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: AppColors.muted, height: 1.5, fontSize: 12)),
                        const SizedBox(height: 15),
                        OutlinedButton.icon(
                          onPressed: c.selectedDay.value.isEmpty ? null : () => Get.to(
                                () => WaitlistScreen(service: widget.service, date: c.selectedDay.value),
                            transition: Transition.rightToLeft,
                          ),
                          icon: const Icon(Icons.notifications_active_outlined),
                          label: const Text('الانضمام لقائمة الانتظار'),
                        ),
                      ],
                    ),
                  )
                else GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: c.slots.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 9,
                      mainAxisSpacing: 9,
                      childAspectRatio: 2.15,
                    ),
                    itemBuilder: (context, index) {
                      final slot = c.slots[index];
                      final startsAt = '${slot.raw['starts_at'] ?? ''}';
                      final selected = c.selectedSlot.value?.raw['starts_at'] == slot.raw['starts_at'];
                      final label = '${slot.raw['time'] ?? slot.raw['label'] ?? slot.name}';
                      return Material(
                        color: selected ? AppColors.action : AppColors.peach,
                        borderRadius: BorderRadius.circular(15),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(15),
                          onTap: startsAt.isEmpty ? null : () => c.selectedSlot.value = slot,
                          child: Container(
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(color: selected ? AppColors.action : AppColors.line),
                            ),
                            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800,
                                    color: selected ? Colors.white : AppColors.ink)),
                          ),
                        ),
                      );
                    },
                  ),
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

              const SizedBox(height: 22),
              const _SectionTitle(
                title: 'معلومات المراجع',
                subtitle: 'أدخلي العمر لإكمال الحجز',
              ),
              const SizedBox(height: 10),
              TextField(
                controller: ageController,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'العمر *',
                  hintText: 'العمر بالسنوات',
                  prefixIcon: Icon(Icons.cake_outlined),
                  helperText: 'العمر من 1 إلى 120 سنة',
                ),
              ),
              const SizedBox(height: 18),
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
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'طريقة الدفع',
                      style: TextStyle(
                        color: AppColors.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 9),
                    InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => setState(() => paymentMethod = 'cash'),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.peach,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: paymentMethod == 'cash'
                                ? AppColors.action
                                : AppColors.line,
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.payments_outlined,
                              color: AppColors.action,
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'الدفع عند الحضور',
                                    style: TextStyle(
                                      color: AppColors.ink,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'ادفعي في العيادة عند زيارتك',
                                    style: TextStyle(
                                      color: AppColors.muted,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              paymentMethod == 'cash'
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              color: AppColors.action,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'ملخص الحجز',
                      style: TextStyle(
                        color: AppColors.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 9),
                    _SummaryLine(label: 'الخدمة', value: widget.service.name),
                    _SummaryLine(
                      label: 'التاريخ',
                      value: c.selectedDay.value.isEmpty
                          ? 'لم يتم الاختيار'
                          : c.selectedDay.value,
                    ),
                    _SummaryLine(
                      label: 'الوقت',
                      value: c.selectedSlot.value == null
                          ? 'لم يتم الاختيار'
                          : '${c.selectedSlot.value!.raw['time'] ?? c.selectedSlot.value!.raw['label'] ?? c.selectedSlot.value!.raw['starts_at'] ?? ''}',
                    ),
                    if (widget.service.price.isNotEmpty)
                      _SummaryLine(label: 'السعر', value: widget.service.price),
                    if (c.couponResult.value != null) ...[
                      _SummaryLine(
                        label: 'الخصم',
                        value: '${c.couponResult.value!['discount_label'] ?? c.couponResult.value!['discount'] ?? c.couponResult.value!['discount_amount'] ?? 'تم التحقق'}',
                      ),
                      _SummaryLine(
                        label: 'الإجمالي بعد الخصم',
                        value: '${c.couponResult.value!['final_price'] ?? c.couponResult.value!['discounted_price'] ?? c.couponResult.value!['total_after_discount'] ?? 'يُحدده الخادم'}',
                        emphasize: true,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
              if (c.bookingError.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(c.bookingError.value, style: const TextStyle(color: AppColors.danger))),
              FilledButton.icon(onPressed: c.submitting.value || c.loadingSlots.value || c.loadingDays.value ? null : _confirm,
                  icon: c.submitting.value ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.calendar_month_rounded),
                  label: Text(UserGetStorage().isLoggedIn ? 'تأكيد الحجز' : 'تسجيل الدخول ومتابعة الحجز')),
              const SizedBox(height: 8),
              const Text('لن يتم تأكيد الموعد إلا بعد قبول الطلب من الخادم.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, fontSize: 11)),
            ]),
          )),
        ));
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.left,
              style: TextStyle(
                color: emphasize ? AppColors.action : AppColors.ink,
                fontSize: 12,
                fontWeight: emphasize ? FontWeight.w900 : FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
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
