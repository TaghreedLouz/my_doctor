import 'package:get/get.dart';
import '../api/api_client.dart';
import '../api/api_settings.dart';
import '../models/customer.dart';
import '../preferences/user_getstorage.dart';

class AuthGetxController extends GetxController {
  final api = ApiClient.instance;
  final storage = UserGetStorage();
  final isLoading = false.obs;
  final isProfileLoading = false.obs;
  final profileError = ''.obs;
  final user = Rxn<Customer>();
  bool get loggedIn => storage.isLoggedIn;

  @override
  void onInit() {
    user.value = storage.getUser();
    super.onInit();
    if (loggedIn) fetchProfile();
  }

  Future<void> fetchProfile() async {
    if (!loggedIn) return;
    isProfileLoading.value = true;
    profileError.value = '';
    try {
      final res = await api.get(ApiSettings.profile, authenticated: true);
      dynamic value = res['data'];
      for (var i = 0; i < 3; i++) {
        if (value is Map && value.containsKey('data')) value = value['data']; else break;
      }
      final data = value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
      final profileData = data['user'] ?? data['customer'] ?? data['client'];
      final raw = profileData is Map ? Map<String, dynamic>.from(profileData) : data;
      if (raw.isEmpty) throw Exception('رد الحساب من الخادم فارغ.');
      final customer = Customer.fromJson(raw);
      user.value = customer;
      await storage.save(customer, storage.getToken());
    } catch (e) {
      profileError.value = e.toString().replaceFirst('Exception: ', '').trim();
    } finally { isProfileLoading.value = false; }
  }

  Future<bool> login(String email, String password) async {
    isLoading.value = true;
    try {
      final res = await api.postPublic(ApiSettings.login, {
        'email': email.trim(), 'password': password, 'device_name': 'My Doctor Flutter',
      });
      dynamic rawData = res['data'];
      if (rawData is Map && rawData['data'] is Map) rawData = rawData['data'];
      final data = rawData is Map ? Map<String, dynamic>.from(rawData) : <String, dynamic>{};
      final token = '${data['token'] ?? data['access_token'] ?? ''}';
      if (token.isEmpty) throw Exception('لم يرجع الخادم رمز الدخول');
      final profileData = data['user'] ?? data['customer'] ?? data['client'];
      final rawUser = profileData is Map ? Map<String, dynamic>.from(profileData) : {'email': email};
      final customer = Customer.fromJson(rawUser);
      await storage.save(customer, token);
      user.value = customer;
      Get.snackbar('أهلًا بك', 'تم تسجيل الدخول بنجاح');
      return true;
    } catch (e) {
      Get.snackbar('تعذر تسجيل الدخول', e.toString().replaceFirst('Exception: ', ''));
      return false;
    } finally { isLoading.value = false; }
  }

  Future<bool> register(String name, String email, String phone, String password, {String? passwordConfirmation}) async {
    final confirmation = passwordConfirmation ?? password;
    if (password != confirmation) {
      Get.snackbar('كلمتا المرور غير متطابقتين', 'تأكدي من كتابة كلمة المرور نفسها في الحقلين.');
      return false;
    }
    if (name.trim().isEmpty || email.trim().isEmpty || phone.trim().isEmpty || password.isEmpty) {
      Get.snackbar('بيانات ناقصة', 'أكملي الاسم والبريد الإلكتروني ورقم الهاتف وكلمة المرور.');
      return false;
    }
    isLoading.value = true;
    try {
      final res = await api.postPublic(ApiSettings.register, {
        'name': name.trim(), 'email': email.trim(), 'phone': phone.trim(),
        'password': password, 'password_confirmation': confirmation,
        'device_name': 'My Doctor Flutter',
      });
      dynamic rawData = res['data'];
      if (rawData is Map && rawData['data'] is Map) rawData = rawData['data'];
      final data = rawData is Map ? Map<String, dynamic>.from(rawData) : <String, dynamic>{};
      final token = '${data['token'] ?? data['access_token'] ?? ''}';
      if (token.isNotEmpty) {
        final profileData = data['user'] ?? data['customer'] ?? data['client'];
        final rawUser = profileData is Map ? Map<String, dynamic>.from(profileData) :
          {'name': name, 'email': email, 'phone': phone};
        final customer = Customer.fromJson(rawUser);
        await storage.save(customer, token);
        user.value = customer;
      } else {
        // Do not leave an old session active when registration succeeds
        // without issuing a token for the newly created account.
        await storage.logout();
        user.value = null;
      }
      return true;
    } catch (e) {
      Get.snackbar('تعذر إنشاء الحساب', e.toString().replaceFirst('Exception: ', ''));
      return false;
    } finally { isLoading.value = false; }
  }

  Future<bool> updateProfile({required String name, required String phone}) async {
    if (!loggedIn) {
      Get.snackbar('يلزم تسجيل الدخول', 'سجّلي الدخول لتعديل بيانات حسابك.');
      return false;
    }
    final cleanName = name.trim();
    final cleanPhone = phone.trim();
    if (cleanName.isEmpty) {
      Get.snackbar('بيانات ناقصة', 'أدخلي الاسم الكامل.');
      return false;
    }
    isLoading.value = true;
    try {
      final res = await api.put(ApiSettings.updateProfile, {
        'name': cleanName,
        'phone': cleanPhone,
      });
      final data = res['data'];
      dynamic raw = data;
      if (raw is Map && raw['data'] is Map) raw = raw['data'];
      if (raw is Map) {
        final map = Map<String, dynamic>.from(raw);
        final candidate = map['user'] ?? map['customer'] ?? map['client'];
        if (candidate is Map) {
          final updated = Customer.fromJson(Map<String, dynamic>.from(candidate));
          user.value = updated;
          await storage.save(updated, storage.getToken());
        } else if (user.value != null) {
          final old = user.value!;
          final updated = Customer(
            id: old.id,
            name: cleanName,
            email: old.email,
            phone: cleanPhone,
            avatar: old.avatar,
            reliability: old.reliability,
          );
          user.value = updated;
          await storage.save(updated, storage.getToken());
        }
      }
      // Refresh authoritative profile data; a successful PUT remains successful
      // even if the follow-up GET is temporarily unavailable.
      await fetchProfile();
      Get.snackbar('تم الحفظ', '${res['message'] ?? 'تم تحديث بيانات حسابك.'}');
      return true;
    } catch (e) {
      Get.snackbar('تعذر حفظ الحساب', e.toString().replaceFirst('Exception: ', '').trim());
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> logout() async {
    try { if (loggedIn) await api.post(ApiSettings.logout); } catch (_) {}
    await storage.logout();
    user.value = null;
    Get.snackbar('تم تسجيل الخروج', 'نراك قريبًا');
  }
}
