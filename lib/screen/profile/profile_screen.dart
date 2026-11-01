import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../api/api_client.dart';
import '../../api/api_settings.dart';
import '../../getx_controller/auth_getx_controller.dart';
import '../../getx_controller/home_getx_controller.dart';
import '../../preferences/user_getstorage.dart';
import '../../utils/app_colors.dart';
import '../auth/login_screen.dart';
import '../auth/register_screen.dart';
import '../home/catalog_screen.dart';
import '../home/home_screen.dart';
import '../notifications/notifications_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AuthGetxController>();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.ink,
          elevation: 0,
          centerTitle: true,
          title: const Text(
            'حسابي',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
          ),
          actions: [
            Obx(() => IconButton(
              tooltip: 'تحديث بيانات الحساب',
              onPressed: controller.isProfileLoading.value
                  ? null
                  : controller.fetchProfile,
              icon: controller.isProfileLoading.value
                  ? const SizedBox(
                width: 19,
                height: 19,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
                  : const Icon(Icons.refresh_rounded),
            )),
          ],
        ),
        body: Obx(() {
          final user = controller.user.value ?? UserGetStorage().getUser();

          if (!controller.loggedIn) {
            return _SignedOutView(
              onLogin: () => Get.to(
                    () => LoginScreen(onAuthenticated: controller.fetchProfile),
                transition: Transition.rightToLeft,
              ),
              onRegister: () => Get.to(
                    () => RegisterScreen(onAuthenticated: controller.fetchProfile),
                transition: Transition.rightToLeft,
              ),
            );
          }

          final name = user?.name.trim().isNotEmpty == true
              ? user!.name.trim()
              : 'مستخدم دوري';
          final email = user?.email.trim() ?? '';
          final phone = user?.phone.trim() ?? '';
          final avatar = user?.avatar.trim() ?? '';
          final reliability = _asDouble(user?.reliability);

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: controller.fetchProfile,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                if (controller.profileError.value.isNotEmpty)
                  _ProfileErrorNotice(
                    message: controller.profileError.value,
                    onRetry: controller.fetchProfile,
                  ),
                _ProfileHeader(
                  name: name,
                  email: email,
                  phone: phone,
                  avatar: avatar,
                  reliability: reliability,
                  onEdit: () => Get.to(
                        () => _EditProfileScreen(
                      name: user?.name ?? '',
                      phone: user?.phone ?? '',
                    ),
                    transition: Transition.rightToLeft,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(21),
                    border: Border.all(color: AppColors.line),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.ink.withValues(alpha: .025),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      _ProfileMenuTile(
                        icon: Icons.notifications_none_rounded,
                        title: 'الإشعارات',
                        onTap: () => Get.to(
                              () => const NotificationsScreen(),
                          transition: Transition.rightToLeft,
                        ),
                      ),
                      _ProfileMenuTile(
                        icon: Icons.groups_2_outlined,
                        title: 'الفريق',
                        onTap: () => Get.to(
                              () => const CatalogScreen(doctors: true),
                          transition: Transition.rightToLeft,
                        ),
                      ),
                      _ProfileMenuTile(
                        icon: Icons.star_border_rounded,
                        title: 'آراء العمليات',
                        onTap: () => Get.to(
                              () => const _ReviewsScreen(),
                          transition: Transition.rightToLeft,
                        ),
                      ),
                      _ProfileMenuTile(
                        icon: Icons.insights_rounded,
                        title: 'أفضل وقت للزيارة',
                        onTap: () => Get.to(
                              () => const BusyHoursScreen(),
                          transition: Transition.rightToLeft,
                        ),
                        showDivider: false,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(19),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(19),
                    onTap: () {
                      final place = Get.isRegistered<HomeGetxController>()
                          ? Map<String, dynamic>.from(
                        Get.find<HomeGetxController>().place,
                      )
                          : <String, dynamic>{};
                      Get.to(
                            () => PlaceDetailsScreen(initialPlace: place),
                        transition: Transition.rightToLeft,
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(19),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: AppColors.mint.withValues(alpha: .35),
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(color: AppColors.line),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(11),
                              child: Image.asset(
                                'assets/images/logo.png',
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.health_and_safety_rounded,
                                  color: AppColors.primary,
                                  size: 30,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'دوري — رعايتك الصحية',
                                  style: TextStyle(
                                    color: AppColors.ink,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 13,
                                  ),
                                ),
                                SizedBox(height: 5),
                                Text(
                                  'اضغطي للاطلاع على تفاصيل المنشأة وخدماتها ومعلومات التواصل.',
                                  style: TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 11,
                                    height: 1.7,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.arrow_forward_ios_outlined,
                            color: AppColors.muted,
                            size: 16,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    backgroundColor: AppColors.surface,
                    side: BorderSide(color: AppColors.line),
                    minimumSize: const Size.fromHeight(49),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  onPressed: () async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                        title: const Text('تسجيل الخروج'),
                        content: const Text('هل تريدين تسجيل الخروج من حسابك؟'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(dialogContext, false),
                            child: const Text('تراجع'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(dialogContext, true),
                            child: const Text('خروج'),
                          ),
                        ],
                      ),
                    );
                    if (confirmed == true) await controller.logout();
                  },
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: const Text(
                    'تسجيل الخروج',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 12),
                const Center(
                  child: Text(
                    'دوري • منصة الحجوزات',
                    style: TextStyle(color: AppColors.muted, fontSize: 10),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _SignedOutView extends StatelessWidget {
  const _SignedOutView({required this.onLogin, required this.onRegister});

  final VoidCallback onLogin;
  final VoidCallback onRegister;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: const BoxDecoration(
              color: AppColors.palePink,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person_outline_rounded,
              size: 44,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'سجّلي الدخول لإدارة حسابك وحجوزاتك',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: 230,
            child: FilledButton(
              onPressed: onLogin,
              child: const Text('تسجيل الدخول'),
            ),
          ),
          TextButton(
            onPressed: onRegister,
            child: const Text('إنشاء حساب جديد'),
          ),
        ],
      ),
    ),
  );
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.name,
    required this.email,
    required this.phone,
    required this.avatar,
    required this.reliability,
    required this.onEdit,
  });

  final String name;
  final String email;
  final String phone;
  final String avatar;
  final double? reliability;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? 'د' : name.trim().characters.first;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            AppColors.pink.withValues(alpha: .48),
            AppColors.surface,
            AppColors.mint.withValues(alpha: .42),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.line),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: .025),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              _ProfileAvatar(avatar: avatar, initial: initial),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: AppColors.ink,
                      ),
                    ),
                    if (email.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          email,
                          textAlign: TextAlign.right,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                    if (phone.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          phone,
                          textAlign: TextAlign.right,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: 'تعديل بيانات الحساب',
                onPressed: onEdit,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.surface.withValues(alpha: .85),
                  foregroundColor: AppColors.primary,
                  shape: const CircleBorder(),
                ),
                icon: const Icon(Icons.edit_outlined),
              ),
            ],
          ),
          if (reliability != null) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Text(
                  '${reliability!.toStringAsFixed(0)} / 100',
                  style: const TextStyle(
                    color: AppColors.success,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const Spacer(),
                const Text(
                  'مؤشر الالتزام',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 7),
            ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: LinearProgressIndicator(
                value: (reliability! / 100).clamp(0.0, 1.0).toDouble(),
                minHeight: 8,
                color: AppColors.success,
                backgroundColor: AppColors.line,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({required this.avatar, required this.initial});

  final String avatar;
  final String initial;

  @override
  Widget build(BuildContext context) {
    if (avatar.startsWith('https://') || avatar.startsWith('http://')) {
      return ClipOval(
        child: Image.network(
          avatar,
          width: 62,
          height: 62,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _initialAvatar(),
        ),
      );
    }
    return _initialAvatar();
  }

  Widget _initialAvatar() => CircleAvatar(
    radius: 31,
    backgroundColor: AppColors.primary,
    child: Text(
      initial,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 24,
        fontWeight: FontWeight.bold,
      ),
    ),
  );
}

class _ProfileErrorNotice extends StatelessWidget {
  const _ProfileErrorNotice({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(
      color: AppColors.dangerSoft,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        const Icon(Icons.info_outline_rounded, color: AppColors.danger),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'تعذّر تحديث بيانات الحساب: $message',
            style: const TextStyle(
              color: AppColors.danger,
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ),
        IconButton(
          tooltip: 'إعادة المحاولة',
          onPressed: () => onRetry(),
          icon: const Icon(Icons.refresh_rounded, color: AppColors.danger),
        ),
      ],
    ),
  );
}

class _ProfileMenuTile extends StatelessWidget {
  const _ProfileMenuTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.showDivider = true,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool showDivider;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            child: Row(
              children: [
                // With RTL: feature icon on the right, chevron on the left.
                Icon(icon, color: AppColors.primary, size: 23),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                const Icon(
                  Icons.arrow_forward_ios_outlined,
                  color: AppColors.muted,
                  size: 16,
                ),
              ],
            ),
          ),
        ),
      ),
      if (showDivider)
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Divider(height: 1, color: AppColors.line),
        ),
    ],
  );
}

class _EditProfileScreen extends StatefulWidget {
  const _EditProfileScreen({required this.name, required this.phone});

  final String name;
  final String phone;

  @override
  State<_EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<_EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController =
  TextEditingController(text: widget.name);
  late final TextEditingController _phoneController =
  TextEditingController(text: widget.phone);
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final authController = Get.find<AuthGetxController>();

    try {
      final success = await authController.updateProfile(
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
      );

      if (!mounted) return;

      if (success) {
        // Refresh the profile data so the previous screen shows the new values.
        await authController.fetchProfile();
        if (!mounted) return;

        Get.back();
        Get.snackbar(
          'تم بنجاح',
          'تم تحديث بيانات حسابك بنجاح',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: AppColors.success.withValues(alpha: .12),
          colorText: AppColors.ink,
          margin: const EdgeInsets.all(16),
          borderRadius: 14,
          duration: const Duration(seconds: 3),
          icon: const Icon(
            Icons.check_circle_rounded,
            color: AppColors.success,
          ),
        );
      } else {
        Get.snackbar(
          'لم يتم التعديل',
          'تعذّر حفظ التغييرات، يرجى المحاولة مرة أخرى.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: AppColors.dangerSoft,
          colorText: AppColors.danger,
          margin: const EdgeInsets.all(16),
          borderRadius: 14,
        );
      }
    } catch (e) {
      if (mounted) {
        Get.snackbar(
          'حدث خطأ',
          e.toString().replaceFirst('Exception: ', ''),
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: AppColors.dangerSoft,
          colorText: AppColors.danger,
          margin: const EdgeInsets.all(16),
          borderRadius: 14,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AuthGetxController>();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('تعديل الحساب')),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.mint.withValues(alpha: .35),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Text(
                  'يمكن تعديل الاسم ورقم الهاتف فقط؛ البريد الإلكتروني مرتبط بحسابك.',
                  style: TextStyle(color: AppColors.muted, height: 1.6),
                ),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _nameController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'الاسم الكامل',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'أدخلي الاسم الكامل'
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.right,
                decoration: const InputDecoration(
                  labelText: 'رقم الهاتف',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                validator: (value) {
                  final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
                  return digits.length >= 6 ? null : 'أدخلي رقم هاتف صحيحًا';
                },
              ),
              const SizedBox(height: 24),
              Obx(() => FilledButton(
                onPressed: _saving || controller.isLoading.value
                    ? null
                    : _save,
                child: _saving || controller.isLoading.value
                    ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
                    : const Text('حفظ التعديلات'),
              )),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReviewsScreen extends StatefulWidget {
  const _ReviewsScreen();

  @override
  State<_ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends State<_ReviewsScreen> {
  bool _loading = true;
  String _error = '';
  List<dynamic> _reviews = <dynamic>[];

  @override
  void initState() {
    super.initState();
    _load();
  }

  dynamic _unwrap(dynamic value) {
    var current = value;
    for (var i = 0; i < 3; i++) {
      if (current is Map && current.containsKey('data')) {
        final keys = current.keys.map((key) => '$key').toSet();
        const envelopeKeys = {'data', 'meta', 'message', 'success'};
        if (keys.every(envelopeKeys.contains)) {
          current = current['data'];
          continue;
        }
      }
      break;
    }
    return current;
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = '';
      });
    }

    try {
      final response = await ApiClient.instance.get(
        ApiSettings.reviews,
        authenticated: false,
      );
      final payload = _unwrap(response['data']);

      if (payload is List) {
        _reviews = payload;
      } else if (payload is Map && payload['data'] is List) {
        _reviews = payload['data'] as List;
      } else if (payload is Map && payload['reviews'] is List) {
        _reviews = payload['reviews'] as List;
      } else {
        _reviews = <dynamic>[];
      }
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '').trim();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _ratingText(dynamic value) {
    dynamic average = value;
    dynamic count;
    if (value is Map) {
      average = value['average'] ?? value['avg'] ?? value['value'] ?? value['score'];
      count = value['count'] ?? value['reviews_count'] ?? value['reviewsCount'];
    }

    final parsed = average is num ? average.toDouble() : double.tryParse('$average');
    final parsedCount = count is num ? count.toInt() : int.tryParse('$count');

    if (parsed == null || !parsed.isFinite || parsed <= 0) {
      return parsedCount != null && parsedCount > 0
          ? '$parsedCount تقييم'
          : 'لا يوجد تقييم';
    }
    return parsedCount != null && parsedCount > 0
        ? '${parsed.toStringAsFixed(1)} ($parsedCount)'
        : parsed.toStringAsFixed(1);
  }

  String _safeText(dynamic value, {String fallback = ''}) {
    if (value == null || value is Map || value is List) return fallback;
    final text = value.toString().trim();
    return text.isEmpty ? fallback : text;
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('آراء العمليات'),
          actions: [
            IconButton(
              tooltip: 'تحديث التقييمات',
              onPressed: _loading ? null : _load,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error.isNotEmpty
            ? _RetryState(message: _error, onRetry: _load)
            : _reviews.isEmpty
            ? const _EmptyState(
          icon: Icons.star_outline_rounded,
          message: 'لا توجد تقييمات متاحة حاليًا',
        )
            : RefreshIndicator(
          onRefresh: _load,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            itemCount: _reviews.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final item = _reviews[index];
              if (item is! Map) return const SizedBox.shrink();
              final row = Map<String, dynamic>.from(item);
              final customer = row['customer'] is Map
                  ? Map<String, dynamic>.from(row['customer'])
                  : <String, dynamic>{};
              final service = row['service'] is Map
                  ? Map<String, dynamic>.from(row['service'])
                  : <String, dynamic>{};
              final name = _safeText(
                row['customer_name'] ?? customer['name'] ?? row['name'],
                fallback: 'زائر',
              );
              final comment = _safeText(
                row['comment'] ?? row['review'] ?? row['text'],
                fallback: 'لم يضف صاحب التقييم تعليقًا.',
              );
              final serviceName = _safeText(
                service['name'] ?? row['service_name'],
              );

              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            style: const TextStyle(
                              color: AppColors.ink,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.star_rounded,
                          color: AppColors.gold,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          _ratingText(row['rating']),
                          style: const TextStyle(
                            color: AppColors.ink,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    if (serviceName.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        serviceName,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      comment,
                      style: const TextStyle(
                        color: AppColors.ink,
                        height: 1.6,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _RetryState extends StatelessWidget {
  const _RetryState({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off_rounded, color: AppColors.muted, size: 42),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.ink, height: 1.5),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => onRetry(),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('إعادة المحاولة'),
          ),
        ],
      ),
    ),
  );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.muted, size: 38),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted, height: 1.5),
          ),
        ],
      ),
    ),
  );
}

double? _asDouble(dynamic value) {
  final result = value is num ? value.toDouble() : double.tryParse('$value');
  if (result == null || !result.isFinite) return null;
  return result.clamp(0.0, 100.0).toDouble();
}
