import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'getx_controller/home_getx_controller.dart';
import 'getx_controller/auth_getx_controller.dart';
import 'screen/splash_screen.dart';
import 'utils/app_colors.dart';
import 'utils/route_observer.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GetStorage.init();
  await initializeDateFormatting('ar');
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));
  Get.put(AuthGetxController(), permanent: true);
  Get.put(HomeGetxController(), permanent: true);
  runApp(const MyDoctorApp());
}

class MyDoctorApp extends StatelessWidget {
  const MyDoctorApp({super.key});
  @override
  Widget build(BuildContext context) => GetMaterialApp(
    title: 'My Doctor',
    debugShowCheckedModeBanner: false,
    locale: const Locale('ar'),
    fallbackLocale: const Locale('ar'),
    supportedLocales: const [
      Locale('ar'),
      Locale('en'),
    ],
    localizationsDelegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    builder: (context, child) => Directionality(
      // Arabic is the primary app language; this also covers custom widgets
      // that do not inherit directional layouts from Material components.
      textDirection: TextDirection.rtl,
      child: child ?? const SizedBox.shrink(),
    ),
    navigatorObservers: [doriRouteObserver],
    theme: AppTheme.build(),
    defaultTransition: Transition.cupertino,
    transitionDuration: const Duration(milliseconds: 280),
    home: const SplashScreen(),
  );
}
