import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../getx_controller/auth_getx_controller.dart';
import '../../utils/app_colors.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.onAuthenticated});
  final Future<void> Function()? onAuthenticated;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();
  bool obscure = true;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = Get.find<AuthGetxController>();
    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.transparent),
      body: Stack(children: [
        Positioned(top: -75, right: -65, child: _orb(210, AppColors.mint.withValues(alpha: .72))),
        Positioned(bottom: -70, left: -70, child: _orb(200, AppColors.pink.withValues(alpha: .63))),
        SafeArea(
          child: Form(
            key: form,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
              children: [
                Center(
                  child: Container(
                    width: 82,
                    height: 82,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: AppColors.line),
                      boxShadow: [BoxShadow(color: AppColors.action.withValues(alpha: .09), blurRadius: 24, offset: const Offset(0, 9))],
                    ),
                    child: const Icon(Icons.medical_services_rounded, size: 42, color: AppColors.action),
                  ),
                ),
                const SizedBox(height: 22),
                const Text('أهلًا بعودتك', textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: AppColors.ink)),
                const SizedBox(height: 8),
                const Text('سجّلي الدخول لإتمام الحجز ومتابعة مواعيدك الطبية.',
                  textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, height: 1.6)),
                const SizedBox(height: 28),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: AppColors.line)),
                  child: Column(children: [
                    TextFormField(
                      controller: email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.username, AutofillHints.email],
                      decoration: const InputDecoration(labelText: 'البريد الإلكتروني', prefixIcon: Icon(Icons.alternate_email_rounded)),
                      validator: (v) {
                        final value = (v ?? '').trim();
                        return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value)
                            ? null : 'أدخلي بريدًا إلكترونيًا صحيحًا';
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: password,
                      obscureText: obscure,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
                      onFieldSubmitted: (_) => _submit(c),
                      decoration: InputDecoration(
                        labelText: 'كلمة المرور',
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        suffixIcon: IconButton(
                          tooltip: obscure ? 'إظهار كلمة المرور' : 'إخفاء كلمة المرور',
                          onPressed: () => setState(() => obscure = !obscure),
                          icon: Icon(obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                        ),
                      ),
                      validator: (v) => v == null || v.isEmpty ? 'أدخلي كلمة المرور' : null,
                    ),
                    const SizedBox(height: 22),
                    Obx(() => FilledButton(
                      onPressed: c.isLoading.value ? null : () => _submit(c),
                      child: c.isLoading.value
                          ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Text('تسجيل الدخول'),
                    )),
                  ]),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () => Get.to(() => RegisterScreen(
                    onAuthenticated: widget.onAuthenticated,
                    closeLoginAfterRegistration: widget.onAuthenticated != null,
                  )),
                  child: const Text('ليس لديك حساب؟ إنشاء حساب جديد'),
                ),
              ],
            ),
          ),
        ),
      ]),
    );
  }

  Future<void> _submit(AuthGetxController controller) async {
    if (!form.currentState!.validate()) return;
    final ok = await controller.login(email.text, password.text);
    if (!ok || !mounted) return;
    final callback = widget.onAuthenticated;
    if (Get.key.currentState?.canPop() == true) Get.back(result: true);
    if (callback != null) await callback();
  }

  Widget _orb(double size, Color color) => Container(
    width: size, height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
  );
}
