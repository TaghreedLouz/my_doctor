import 'package:get/get.dart';
import '../api/api_client.dart';
import '../api/api_settings.dart';
import '../models/api_item.dart';

class BookingGetxController extends GetxController {
  final api = ApiClient.instance;
  final days = <ApiItem>[].obs;
  final slots = <ApiItem>[].obs;
  final bookings = <ApiItem>[].obs;
  final loading = false.obs;
  final loadingDays = false.obs;
  final loadingSlots = false.obs;
  final submitting = false.obs;
  final couponChecking = false.obs;
  final couponResult = Rxn<Map<String, dynamic>>();
  final selectedDay = ''.obs;
  final selectedSlot = Rxn<ApiItem>();
  final selectedServiceId = Rxn<dynamic>();
  final selectedStaffId = Rxn<dynamic>();
  final error = ''.obs;
  final bookingError = ''.obs;
  final lastCreatedBooking = Rxn<Map<String, dynamic>>();
  final lastClaimedBooking = Rxn<Map<String, dynamic>>();
  final currentBooking = Rxn<Map<String, dynamic>>();
  final waitlist = <ApiItem>[].obs;
  final waitlistLoading = false.obs;
  final waitlistError = ''.obs;
  final slotAlternatives = <ApiItem>[].obs;
  int _bookingsRequestId = 0;
  int _daysRequestId = 0;
  int _slotsRequestId = 0;
  String? _loadedBookingsScope;

  Map<String, dynamic> _payload(dynamic value) {
    var v = value;
    for (var i = 0; i < 4; i++) {
      if (v is Map && v.containsKey('data') && v.keys.every((k) => k == 'data' || k == 'meta' || k == 'message' || k == 'success')) {
        v = v['data'];
      } else break;
    }
    return v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
  }

  List<dynamic> _list(dynamic value) {
    var v = value;
    for (var i = 0; i < 4; i++) {
      if (v is Map) {
        v = v['data'] ?? v['items'] ?? v['results'] ?? v['bookings'] ?? v['slots'] ?? v['days'] ?? v['waitlist'];
      } else break;
    }
    return v is List ? v : <dynamic>[];
  }

  List<ApiItem> _parse(dynamic value) => _list(value)
      .whereType<Map>()
      .map((e) => ApiItem.fromJson(Map<String, dynamic>.from(e)))
      .toList();

  int _int(dynamic v) => v is int ? v : int.tryParse('$v') ?? 0;

  Future<void> fetchDays(dynamic serviceId) async {
    final requestId = ++_daysRequestId;
    ++_slotsRequestId;
    loadingSlots.value = false;
    if (serviceId == null || '$serviceId'.trim().isEmpty) {
      error.value = 'معرّف الخدمة غير متوفر؛ ارجعي للخدمات واختاري خدمة صحيحة.';
      selectedServiceId.value = null;
      days.clear(); slots.clear(); selectedSlot.value = null;
      loadingDays.value = false;
      return;
    }
    if ('${selectedServiceId.value ?? ''}' != '$serviceId') {
      selectedStaffId.value = null;
    }
    selectedServiceId.value = serviceId;
    selectedDay.value = '';
    selectedSlot.value = null;
    days.clear(); slots.clear(); error.value = '';
    loadingDays.value = true;
    try {
      final res = await api.get(ApiSettings.availabilityDays,
          query: {'service_id': '$serviceId', 'days': '14'}, authenticated: false);
      final parsed = _parse(res['data']);
      if (requestId != _daysRequestId) return;
      days.assignAll(parsed);
      final firstAvailable = parsed.firstWhereOrNull((d) => _int(d.raw['slots_count']) > 0);
      if (firstAvailable != null && '${firstAvailable.raw['date'] ?? ''}'.isNotEmpty) {
        selectedDay.value = '${firstAvailable.raw['date']}';
        await fetchSlots(selectedDay.value);
      } else if (parsed.isEmpty) {
        error.value = 'لم يرجع الخادم أيامًا متاحة لهذه الخدمة حاليًا.';
      } else {
        error.value = 'لا توجد مواعيد متاحة خلال الأيام القادمة.';
      }
    } catch (e) {
      if (requestId == _daysRequestId) error.value = _message(e);
    } finally {
      if (requestId == _daysRequestId) loadingDays.value = false;
    }
  }

  Future<void> fetchSlots(String date) async {
    if (date.trim().isEmpty || selectedServiceId.value == null) return;
    final requestId = ++_slotsRequestId;
    final serviceId = selectedServiceId.value;
    selectedDay.value = date;
    selectedSlot.value = null; // Never reuse a slot from a previous day.
    slots.clear(); error.value = '';
    loadingSlots.value = true;
    try {
      final query = <String, String>{'service_id': '$serviceId', 'date': date};
      if (selectedStaffId.value != null) query['staff_id'] = '${selectedStaffId.value}';
      final res = await api.get(ApiSettings.availabilitySlots, query: query, authenticated: false);
      if (requestId != _slotsRequestId || serviceId != selectedServiceId.value || date != selectedDay.value) return;
      slots.assignAll(_parse(res['data']));
      if (slots.isEmpty) error.value = 'لا توجد أوقات متاحة في هذا اليوم. اختاري يومًا آخر.';
    } catch (e) {
      if (requestId == _slotsRequestId) error.value = _message(e);
    } finally {
      if (requestId == _slotsRequestId) loadingSlots.value = false;
    }
  }

  Future<bool> createBooking({
    String notes = '',
    String? couponCode,
    Map<String, dynamic> answers = const {},
    String paymentMethod = 'cash',
  }) async {
    final slot = selectedSlot.value;
    final startsAt = slot?.raw['starts_at'];

    if (selectedServiceId.value == null) {
      _notify('تعذر الحجز', 'معرّف الخدمة غير موجود. ارجعي واختاري الخدمة من جديد.');
      return false;
    }

    if (selectedDay.value.isEmpty || slot == null || startsAt == null || '$startsAt'.trim().isEmpty) {
      _notify('اختاري الموعد', 'اختاري يومًا ووقتًا متاحًا قبل تأكيد الحجز.');
      return false;
    }

    submitting.value = true;
    bookingError.value = '';
    lastCreatedBooking.value = null;
    slotAlternatives.clear();

    try {
      // Send only values that the user actually supplied. The optional
      // intake-fields section has been removed from the booking screen.
      final payload = <String, dynamic>{
        'service_id': selectedServiceId.value,
        'starts_at': startsAt,
        'payment_method': paymentMethod,
      };

      if (selectedStaffId.value != null) {
        payload['staff_id'] = selectedStaffId.value;
      }
      if (notes.trim().isNotEmpty) {
        payload['notes'] = notes.trim();
      }
      if (couponCode != null && couponCode.trim().isNotEmpty) {
        payload['coupon_code'] = couponCode.trim();
      }
      if (answers.isNotEmpty) {
        payload['answers'] = answers;
      }

      final res = await api.post(ApiSettings.bookings, payload);
      var created = _payload(res['data'] ?? res);
      if (created['booking'] is Map) {
        created = Map<String, dynamic>.from(created['booking']);
      } else if (created['data'] is Map && (created['data'] as Map)['booking'] is Map) {
        created = Map<String, dynamic>.from((created['data'] as Map)['booking']);
      }

      final bookingId = created['id'] ?? created['booking_id'];
      if (created.isEmpty || bookingId == null) {
        throw const ApiException(
          'وصل رد من الخادم لكن لم يرجع رقم الحجز المتوقع. لم نعرض الحجز كأنه مكتمل.',
        );
      }

      lastCreatedBooking.value = <String, dynamic>{...created, 'id': bookingId};
      _notify('تم تأكيد الحجز', 'رقم الحجز: ${created['number'] ?? bookingId}');
      return true;
    } catch (e) {
      bookingError.value = _message(e);

      if (e is ApiException && const {'SLOT_UNAVAILABLE', 'SLOT_TAKEN'}.contains(e.code?.toUpperCase())) {
        dynamic details = e.details;
        if (details is Map && details['data'] is Map) details = details['data'];
        final alternatives = details is Map ? details['alternatives'] : null;
        if (alternatives is List) {
          slotAlternatives.assignAll(
            alternatives.whereType<Map>().map(
                  (item) => ApiItem.fromJson(Map<String, dynamic>.from(item)),
            ),
          );
        }
      }

      // If the API returns field-level validation, display it so the rejected
      // field is identifiable instead of showing only a generic error.
      if (e is ApiException && e.details is Map) {
        final details = Map<String, dynamic>.from(e.details as Map);
        final errors = details['errors'] ?? details['fields'] ?? details;
        if (errors is Map) {
          final messages = <String>[];
          errors.forEach((key, value) {
            if (value is List) {
              for (final item in value) {
                if ('$item'.trim().isNotEmpty) messages.add('$key: $item');
              }
            } else if (value != null && '$value'.trim().isNotEmpty) {
              messages.add('$key: $value');
            }
          });
          if (messages.isNotEmpty) {
            bookingError.value = '${bookingError.value}\n${messages.join('\n')}';
          }
        }
      }

      _notify('تعذر تأكيد الحجز', bookingError.value);
      return false;
    } finally {
      submitting.value = false;
    }
  }

  Future<void> fetchBookings({String scope = 'upcoming'}) async {
    final requestId = ++_bookingsRequestId;
    if (_loadedBookingsScope != scope) {
      bookings.clear();
      _loadedBookingsScope = scope;
    }
    loading.value = true; error.value = '';
    try {
      final res = await api.get(ApiSettings.bookings, query: {'scope': scope}, authenticated: true);
      if (requestId == _bookingsRequestId) bookings.assignAll(_parse(res['data']));
    } catch (e) {
      if (requestId == _bookingsRequestId) error.value = _message(e);
    } finally { if (requestId == _bookingsRequestId) loading.value = false; }
  }

  Future<Map<String, dynamic>?> fetchBookingDetails(Object id) async {
    try {
      final res = await api.get(ApiSettings.bookingDetails(id), authenticated: true);
      var data = _payload(res['data']);
      if (data['booking'] is Map) data = Map<String, dynamic>.from(data['booking']);
      if (data.isEmpty) throw const ApiException('لم يرجع الخادم تفاصيل الحجز.');
      currentBooking.value = data;
      return data;
    } catch (e) { error.value = _message(e); _notify('تعذر تحميل الحجز', error.value); return null; }
  }

  Future<bool> cancelBooking(Object id, {String reason = ''}) async {
    submitting.value = true;
    try {
      await api.post(ApiSettings.cancelBooking(id), {'reason': reason.trim()});
      _notify('تم إلغاء الحجز', 'تم تحديث حالة الحجز من الخادم.');
      await fetchBookings(scope: 'upcoming');
      return true;
    } catch (e) { _notify('تعذر إلغاء الحجز', _message(e)); return false; }
    finally { submitting.value = false; }
  }

  Future<bool> rescheduleBooking(Object id, {required String startsAt, dynamic staffId}) async {
    if (startsAt.trim().isEmpty) { _notify('اختاري موعدًا', 'لم يتم تحديد الوقت الجديد.'); return false; }
    submitting.value = true;
    try {
      await api.post(ApiSettings.rescheduleBooking(id), {'starts_at': startsAt, 'staff_id': staffId});
      _notify('تم تغيير الموعد', 'تم تحديث الحجز بنجاح.');
      await fetchBookings(scope: 'upcoming');
      return true;
    } catch (e) { _notify('تعذر تغيير الموعد', _message(e)); return false; }
    finally { submitting.value = false; }
  }

  Future<bool> submitReview(Object id, {required int rating, String comment = ''}) async {
    if (rating < 1 || rating > 5) return false;
    submitting.value = true;
    try {
      await api.post(ApiSettings.reviewBooking(id), {'rating': rating, 'comment': comment.trim()});
      _notify('شكرًا لتقييمك', 'تم إرسال تقييمك إلى الخادم.');
      await fetchBookings(scope: 'past');
      return true;
    } catch (e) { _notify('تعذر إرسال التقييم', _message(e)); return false; }
    finally { submitting.value = false; }
  }

  Future<bool> checkCoupon(String code) async {
    if (code.trim().isEmpty || selectedServiceId.value == null) {
      _notify('كود الخصم', 'أدخلي الكود واختاري الخدمة أولًا.');
      return false;
    }
    couponChecking.value = true;
    couponResult.value = null;
    try {
      final res = await api.post(ApiSettings.checkCoupon, {
        'code': code.trim(),
        'service_id': selectedServiceId.value,
      });
      final data = _payload(res['data']);
      final explicitlyInvalid = data['valid'] == false || data['is_valid'] == false || data['eligible'] == false;
      if (explicitlyInvalid) {
        throw ApiException('${data['message'] ?? res['message'] ?? 'هذا الكوبون غير صالح لهذه الخدمة.'}');
      }
      couponResult.value = data.isEmpty ? <String, dynamic>{'code': code.trim()} : data;
      final discount = data['discount_label'] ?? data['discount'] ?? data['discount_amount'];
      final total = data['final_price'] ?? data['discounted_price'] ?? data['total_after_discount'];
      final message = [
        '${data['message'] ?? res['message'] ?? 'تم التحقق من الكوبون.'}',
        if (discount != null) 'الخصم: $discount',
        if (total != null) 'الإجمالي بعد الخصم: $total',
      ].join('\n');
      _notify('تم التحقق من الكوبون', message);
      return true;
    } catch (e) {
      couponResult.value = null;
      _notify('تعذر التحقق من الكوبون', _message(e));
      return false;
    } finally {
      couponChecking.value = false;
    }
  }

  Future<void> fetchWaitlist() async {
    waitlistLoading.value = true;
    waitlistError.value = '';
    try {
      final res = await api.get(ApiSettings.waitlist, query: {'active': '1'}, authenticated: true);
      waitlist.assignAll(_parse(res['data']));
    } catch (e) {
      waitlistError.value = _message(e);
    } finally {
      waitlistLoading.value = false;
    }
  }

  Future<bool> joinWaitlist({required String date, required String fromTime, required String toTime, String notes = ''}) async {
    if (selectedServiceId.value == null || date.isEmpty) { _notify('بيانات ناقصة', 'اختاري الخدمة واليوم أولًا.'); return false; }
    try {
      await api.post(ApiSettings.waitlist, {'service_id': selectedServiceId.value, 'staff_id': selectedStaffId.value,
        'date': date, 'from_time': fromTime, 'to_time': toTime, 'notes': notes.trim()});
      _notify('تمت الإضافة لقائمة الانتظار', 'سيظهر تحديث طلبك عند تحميل القائمة.');
      await fetchWaitlist(); return true;
    } catch (e) { _notify('تعذر الانضمام', _message(e)); return false; }
  }

  Future<Map<String, dynamic>?> fetchWaitlistDetails(Object id) async {
    try {
      final res = await api.get(ApiSettings.waitlistDetails(id), authenticated: true);
      return _payload(res['data']);
    } catch (e) { _notify('تعذر تحميل حالة الانتظار', _message(e)); return null; }
  }

  Future<bool> claimWaitlist(Object id) async {
    lastClaimedBooking.value = null;
    try {
      final res = await api.post(ApiSettings.claimWaitlist(id));
      var data = _payload(res['data']);
      if (data['booking'] is Map) {
        data = Map<String, dynamic>.from(data['booking']);
      } else if (data['data'] is Map && (data['data'] as Map)['booking'] is Map) {
        data = Map<String, dynamic>.from((data['data'] as Map)['booking']);
      }
      final bookingId = data['id'] ?? data['booking_id'];
      if (bookingId != null) {
        lastClaimedBooking.value = <String, dynamic>{
          ...data,
          'id': bookingId,
        };
      }
      await fetchWaitlist();
      return true;
    } catch (e) {
      _notify('تعذر حجز الموعد المعروض', _message(e));
      return false;
    }
  }

  Future<bool> leaveWaitlist(Object id) async {
    try { await api.delete(ApiSettings.waitlistDetails(id)); await fetchWaitlist(); return true; }
    catch (e) { _notify('تعذر مغادرة قائمة الانتظار', _message(e)); return false; }
  }

  String _message(Object e) => e.toString().replaceFirst('Exception: ', '').trim();
  void _notify(String title, String message) => Get.snackbar(title, message, snackPosition: SnackPosition.BOTTOM, duration: const Duration(seconds: 4));
}
