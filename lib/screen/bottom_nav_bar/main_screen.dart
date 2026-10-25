import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../getx_controller/catalog_getx_controller.dart';
import '../../getx_controller/booking_getx_controller.dart';
import '../../preferences/user_getstorage.dart';
import '../../utils/app_colors.dart';
import '../home/catalog_screen.dart';
import '../home/home_screen.dart';
import '../profile/profile_screen.dart';
import '../booking/bookings_screen.dart';
import '../live/live_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key, this.initialIndex = 0});
  final int initialIndex;
  @override State<MainScreen> createState() => _MainScreenState();
}
class _MainScreenState extends State<MainScreen> {
  late int index = widget.initialIndex.clamp(0, 4).toInt();
  @override void initState() {
    super.initState();
    Get.put(CatalogGetxController(), permanent: true);
    Get.put(BookingGetxController(), permanent: true);
  }
  @override Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(index: index, children: [const HomeScreen(), const CatalogScreen(doctors: false), const BookingsScreen(), LiveScreen(active: index == 3), const ProfileScreen()]),
    bottomNavigationBar: SafeArea(minimum: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: Container(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: AppColors.primaryDark.withValues(alpha: .10), blurRadius: 24, offset: const Offset(0, 7))]),
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 3),
        child: Row(children: [
          _nav(Icons.home_outlined, Icons.home_rounded, 'الرئيسية', 0),
          _nav(Icons.medical_services_outlined, Icons.medical_services_rounded, 'الخدمات', 1),
          _nav(Icons.calendar_month_outlined, Icons.calendar_month_rounded, 'حجوزاتي', 2),
          _nav(Icons.confirmation_number_outlined, Icons.confirmation_number_rounded, 'الدور', 3),
          _nav(Icons.person_outline, Icons.person_rounded, 'حسابي', 4),
        ]))),
  );
  Widget _nav(IconData icon, IconData activeIcon, String label, int i) {
    final active = index == i;
    return Expanded(child: InkWell(borderRadius: BorderRadius.circular(16), onTap: () {
      if (index == i) {
      if (i == 2 && UserGetStorage().isLoggedIn) {
        Get.find<BookingGetxController>().fetchBookings(scope: 'upcoming');
      }
      return;
    }
    setState(() => index = i);
    if (i == 2 && UserGetStorage().isLoggedIn) {
      Get.find<BookingGetxController>().fetchBookings(scope: 'upcoming');
    }
    }, child: Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Column(mainAxisSize: MainAxisSize.min, children: [
      AnimatedContainer(duration: const Duration(milliseconds: 180), padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 3),
        decoration: BoxDecoration(color: active ? AppColors.primary.withValues(alpha: .13) : Colors.transparent, borderRadius: BorderRadius.circular(20)),
        child: Icon(active ? activeIcon : icon, color: active ? AppColors.primary : AppColors.muted, size: 21)),
      const SizedBox(height: 2), Text(label, style: TextStyle(fontFamily: 'Cairo', fontSize: 10,
        color: active ? AppColors.primary : AppColors.muted, fontWeight: active ? FontWeight.w800 : FontWeight.normal)),
    ]))));
  }
}
