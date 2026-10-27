import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../api/api_client.dart';
import '../api/api_settings.dart';
import '../utils/app_colors.dart';
import 'bottom_nav_bar/main_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  )..forward();
  bool checking = true;
  String error = '';

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: AppColors.action,
      systemNavigationBarIconBrightness: Brightness.light,
    ));
    checkServer();
  }

  Future<void> checkServer() async {
    if (mounted) setState(() { checking = true; error = ''; });
    try {
      await ApiClient.instance.get(ApiSettings.ping, authenticated: false);
      if (!mounted) return;
      Get.offAll(() => const MainScreen());
    } catch (e) {
      if (!mounted) return;
      setState(() {
        checking = false;
        error = e.toString().replaceFirst('Exception: ', '').trim();
      });
    }
  }

  void continueBrowsing() {
    Get.offAll(() => const MainScreen());
  }

  @override
  void dispose() {
    _animation.dispose();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: AppColors.background,
      systemNavigationBarIconBrightness: Brightness.dark,
    ));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Container(
      width: double.infinity,
      decoration: const BoxDecoration(gradient: AppColors.brandGradient),
      child: Stack(children: [
        Positioned(top: -80, right: -40, child: _orb(220, AppColors.mint.withValues(alpha: .62))),
        Positioned(bottom: -90, left: -40, child: _orb(250, AppColors.pink.withValues(alpha: .62))),
        SafeArea(child: Center(child: FadeTransition(
          opacity: CurvedAnimation(parent: _animation, curve: Curves.easeOut),
          child: ScaleTransition(
            scale: Tween<double>(begin: .92, end: 1).animate(CurvedAnimation(parent: _animation, curve: Curves.easeOutCubic)),
            child: Padding(padding: const EdgeInsets.symmetric(horizontal: 28), child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 100, height: 100,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: AppColors.line),
                    boxShadow: [BoxShadow(color: AppColors.ink.withValues(alpha: .09), blurRadius: 30, offset: const Offset(0, 14))],
                  ),
                  child:  Image.asset( 'assets/images/logo.png', width: 60, height: 60, fit: BoxFit.contain),
                ),
                const SizedBox(height: 24),
                const Text('My Doctor', style: TextStyle(color: AppColors.ink, fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: .2)),
                const SizedBox(height: 7),
                const Text('رعايتك تبدأ بموعد مناسب', style: TextStyle(color: AppColors.muted, fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 38),
                if (checking) ...[
                  const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.action)),
                  const SizedBox(height: 13),
                  const Text('جارٍ التحقق من الاتصال بـ My Doctor', style: TextStyle(color: AppColors.muted, fontSize: 11)),
                ] else ...[
                  const Icon(Icons.cloud_off_rounded, size: 34, color: AppColors.action),
                  const SizedBox(height: 12),
                  const Text('تعذّر الاتصال بالخادم', style: TextStyle(color: AppColors.ink, fontSize: 17, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 7),
                  Text(error.isEmpty ? 'تحققي من الاتصال بالإنترنت ثم أعيدي المحاولة.' : error,
                    textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, height: 1.5, fontSize: 12)),
                  const SizedBox(height: 18),
                  OutlinedButton.icon(
                    onPressed: checkServer,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.action,
                      side: const BorderSide(color: AppColors.action),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    ),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('إعادة المحاولة'),
                  ),
                  TextButton(onPressed: continueBrowsing,
                    style: TextButton.styleFrom(foregroundColor: AppColors.action),
                    child: const Text('المتابعة إلى التصفح')),
                ],
              ],
            )),
          ),
        ))),
      ]),
    ),
  );

  Widget _orb(double size, Color color) => Container(
    width: size, height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
  );
}
