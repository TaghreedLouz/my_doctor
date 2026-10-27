import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../getx_controller/auth_getx_controller.dart';
import '../../utils/app_colors.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, this.onAuthenticated, this.closeLoginAfterRegistration = false});
  final Future<void> Function()? onAuthenticated;
  final bool closeLoginAfterRegistration;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final phone = TextEditingController();
  final password = TextEditingController();
  final confirmation = TextEditingController();
  bool obscurePassword = true;
  bool obscureConfirmation = true;

  @override
  void dispose() {
    name.dispose(); email.dispose(); phone.dispose(); password.dispose(); confirmation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = Get.find<AuthGetxController>();
    return Scaffold(
      appBar: AppBar(),
      body: Stack(children: [
        Positioned(top: -80, right: -55, child: _orb(190, AppColors.mint.withValues(alpha: .65))),
        Positioned(bottom: -75, left: -60, child: _orb(200, AppColors.pink.withValues(alpha: .62))),
        SafeArea(
          child: Form(
            key: form,
            child: ListView(padding: const EdgeInsets.fromLTRB(22, 4, 22, 28), children: [
              Center(child: Container(width: 70, height: 70,
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(23), border: Border.all(color: AppColors.line)),
                child: const Icon(Icons.person_add_alt_1_rounded, size: 36, color: AppColors.action))),
              const SizedBox(height: 15),
              const Text('إنشاء حساب في My Doctor', textAlign: TextAlign.center,
                style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900, color: AppColors.ink)),
              const SizedBox(height: 7),
              const Text('بياناتك تساعدنا على إدارة مواعيدك بصورة آمنة.', textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted, height: 1.5)),
              const SizedBox(height: 22),
              Container(padding: const EdgeInsets.all(17), decoration: BoxDecoration(color: Colors.white,
                borderRadius: BorderRadius.circular(24), border: Border.all(color: AppColors.line)),
                child: Column(children: [
                  TextFormField(controller: name, textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.name],
                    decoration: const InputDecoration(labelText: 'الاسم الكامل', prefixIcon: Icon(Icons.person_outline_rounded)),
                    validator: (v) => v == null || v.trim().isEmpty ? 'أدخلي الاسم الكامل' : null),
                  const SizedBox(height: 12),
                  TextFormField(controller: email, keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next, autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(labelText: 'البريد الإلكتروني', prefixIcon: Icon(Icons.alternate_email_rounded)),
                    validator: (v) => RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch((v ?? '').trim()) ? null : 'أدخلي بريدًا إلكترونيًا صحيحًا'),
                  const SizedBox(height: 12),
                  TextFormField(controller: phone, keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next, autofillHints: const [AutofillHints.telephoneNumber],
                    decoration: const InputDecoration(labelText: 'رقم الهاتف', hintText: 'أدخلي رقمك مع مفتاح الدولة عند الحاجة', prefixIcon: Icon(Icons.phone_outlined)),
                    validator: (v) {
                      final value = (v ?? '').trim();
                      final digitCount = value.replaceAll(RegExp(r'\D'), '').length;
                      return digitCount >= 6 ? null : 'أدخلي رقم هاتف صحيحًا';
                    }),
                  const SizedBox(height: 12),
                  TextFormField(controller: password, obscureText: obscurePassword,
                    textInputAction: TextInputAction.next, autofillHints: const [AutofillHints.newPassword],
                    decoration: InputDecoration(labelText: 'كلمة المرور', prefixIcon: const Icon(Icons.lock_outline_rounded),
                      suffixIcon: IconButton(tooltip: obscurePassword ? 'إظهار كلمة المرور' : 'إخفاء كلمة المرور',
                        onPressed: () => setState(() => obscurePassword = !obscurePassword),
                        icon: Icon(obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined))),
                    validator: (v) => v == null || v.isEmpty ? 'أدخلي كلمة المرور' : null),
                  const SizedBox(height: 12),
                  TextFormField(controller: confirmation, obscureText: obscureConfirmation,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submit(c),
                    decoration: InputDecoration(labelText: 'تأكيد كلمة المرور', prefixIcon: const Icon(Icons.verified_user_outlined),
                      suffixIcon: IconButton(tooltip: obscureConfirmation ? 'إظهار كلمة المرور' : 'إخفاء كلمة المرور',
                        onPressed: () => setState(() => obscureConfirmation = !obscureConfirmation),
                        icon: Icon(obscureConfirmation ? Icons.visibility_outlined : Icons.visibility_off_outlined))),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'أعيدي كتابة كلمة المرور';
                      if (v != password.text) return 'كلمتا المرور غير متطابقتين';
                      return null;
                    }),
                  const SizedBox(height: 20),
                  Obx(() => FilledButton(
                    onPressed: c.isLoading.value ? null : () => _submit(c),
                    child: c.isLoading.value
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('إنشاء الحساب'),
                  )),
                ])),
              const SizedBox(height: 12),
              TextButton(onPressed: () {
                if (widget.closeLoginAfterRegistration) {
                  Get.back();
                } else {
                  Get.off(() => LoginScreen(onAuthenticated: widget.onAuthenticated));
                }
              }, child: const Text('لديك حساب؟ تسجيل الدخول')),
            ]),
          ),
        ),
      ]),
    );
  }

  Future<void> _submit(AuthGetxController controller) async {
    if (!form.currentState!.validate()) return;
    final ok = await controller.register(name.text, email.text, phone.text, password.text,
      passwordConfirmation: confirmation.text);
    if (!ok || !mounted) return;
    if (controller.loggedIn) {
      if (Get.key.currentState?.canPop() == true) Get.back(result: true);
      final callback = widget.onAuthenticated;
      if (callback != null) {
        if (widget.closeLoginAfterRegistration && Get.key.currentState?.canPop() == true) Get.back(result: true);
        await callback();
      } else {
        Get.snackbar('تم إنشاء الحساب', 'أهلًا بك في My Doctor.');
      }
    } else {
      if (widget.closeLoginAfterRegistration) {
        Get.back();
      } else {
        Get.off(() => LoginScreen(onAuthenticated: widget.onAuthenticated));
      }
      Get.snackbar('تم إنشاء الحساب', 'أنشئ الحساب بنجاح. سجّلي الدخول الآن للمتابعة.');
    }
  }

  Widget _orb(double size, Color color) => Container(width: size, height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, color: color));
}
