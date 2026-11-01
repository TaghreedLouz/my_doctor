import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../getx_controller/catalog_getx_controller.dart';
import '../../getx_controller/booking_getx_controller.dart';
import '../../preferences/user_getstorage.dart';

import '../home/catalog_screen.dart';
import '../home/home_screen.dart';
import '../profile/profile_screen.dart';
import '../booking/bookings_screen.dart';
import '../live/live_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen>
    with SingleTickerProviderStateMixin {

  late int index;
  late AnimationController _ballController;

  int _previousIndex = 0;

  static const int _itemCount = 5;

  static const double _barHeight = 66;
  static const double _ballSize = 48;

  // لوحة الألوان المعتمدة.
  static const Color _background = Color(0xFFF7FFFC);
  static const Color _primary = Color(0xFF238778);
  static const Color _mint = Color(0xFFB7FBED);
  static const Color _pink = Color(0xFFFACBEF);
  static const Color _ink = Color(0xFF243B3A);
  static const Color _muted = Color(0xFF718583);
  static const Color _line = Color(0xFFDCEFEA);

  @override
  void initState() {
    super.initState();

    index = widget.initialIndex.clamp(0, 4).toInt();
    _previousIndex = index;

    Get.put(CatalogGetxController(), permanent: true);
    Get.put(BookingGetxController(), permanent: true);

    // تهيئة حركة الكرة.
    _ballController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
      value: 1,
    );
  }

  @override
  void dispose() {
    _ballController.dispose();
    super.dispose();
  }

  // ==================================================
  // تغيير التبويب
  // ==================================================

  void _changeTab(int i) {
    if (index == i) {
      if (i == 2 && UserGetStorage().isLoggedIn) {
        Get.find<BookingGetxController>()
            .fetchBookings(scope: 'upcoming');
      }
      return;
    }

    _previousIndex = index;

    setState(() {
      index = i;
    });

    // تشغيل قفزة الكرة.
    _ballController.forward(from: 0);

    // تحديث الحجوزات.
    if (i == 2 && UserGetStorage().isLoggedIn) {
      Get.find<BookingGetxController>()
          .fetchBookings(scope: 'upcoming');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,

      body: IndexedStack(
        index: index,
        children: [
          const HomeScreen(),
          const CatalogScreen(doctors: false),
          const BookingsScreen(),
          LiveScreen(active: index == 3),
          const ProfileScreen(),
        ],
      ),

      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(12, 0, 12, 9),
        child: _buildBottomNavigation(),
      ),
    );
  }

  // ==================================================
  // Bottom Navigation Bar
  // ==================================================

  Widget _buildBottomNavigation() {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SizedBox(
        height: _barHeight + 14,
        child: LayoutBuilder(
          builder: (context, constraints) {

            final itemWidth =
                constraints.maxWidth / _itemCount;

            // حساب موقع الكرة من اليمين.
            double ballPosition(int item) {
              return itemWidth * (item + 0.5) -
                  (_ballSize / 2);
            }

            final startRight =
            ballPosition(_previousIndex);

            final endRight =
            ballPosition(index);

            return Stack(
              clipBehavior: Clip.none,
              children: [

                // خلفية شريط التنقل.
                Positioned(
                  left: 0,
                  right: 0,
                  top: 8,
                  height: _barHeight,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(25),
                      border: Border.all(
                        color: _line,
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _primary.withValues(alpha: 0.10),
                          blurRadius: 22,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                  ),
                ),

                // عناصر القائمة.
                Positioned(
                  left: 0,
                  right: 0,
                  top: 8,
                  height: _barHeight,
                  child: Row(
                    children: [

                      _navItem(
                        icon: Icons.home_outlined,
                        label: 'الرئيسية',
                        itemIndex: 0,
                      ),

                      _navItem(
                        icon: Icons.medical_services_outlined,
                        label: 'الخدمات',
                        itemIndex: 1,
                      ),

                      _navItem(
                        icon: Icons.calendar_month_outlined,
                        label: 'حجوزاتي',
                        itemIndex: 2,
                      ),

                      _navItem(
                        icon: Icons.confirmation_number_outlined,
                        label: 'الدور',
                        itemIndex: 3,
                      ),

                      _navItem(
                        icon: Icons.person_outline_rounded,
                        label: 'حسابي',
                        itemIndex: 4,
                      ),
                    ],
                  ),
                ),

                // ==================================================
                // الكرة الخضراء المتحركة
                // ==================================================

                AnimatedBuilder(
                  animation: _ballController,
                  builder: (context, child) {

                    // الحركة الأفقية.
                    final progress =
                    Curves.easeInOutCubic.transform(
                      _ballController.value,
                    );

                    final horizontalPosition =
                        startRight +
                            (endRight - startRight) * progress;

                    // قفزة للأعلى ثم استقرار داخل الشريط.
                    final verticalPosition =
                    TweenSequence<double>([
                      // ترتفع الكرة بقفزة واضحة أثناء انتقالها أفقيًا.
                      TweenSequenceItem(
                        tween: Tween<double>(
                          begin: 8,
                          end: -38,
                        ).chain(
                          CurveTween(
                            curve: Curves.easeOutCubic,
                          ),
                        ),
                        weight: 45,
                      ),

                      // تهبط الكرة مع ارتداد خفيف عند الوصول للتبويب الجديد.
                      TweenSequenceItem(
                        tween: Tween<double>(
                          begin: -38,
                          end: 8,
                        ).chain(
                          CurveTween(
                            curve: Curves.bounceOut,
                          ),
                        ),
                        weight: 55,
                      ),
                    ]).transform(
                      _ballController.value,
                    );

                    return Positioned(
                      right: horizontalPosition,
                      top: verticalPosition,
                      child: child!,
                    );
                  },

                  child: Container(
                    width: _ballSize,
                    height: _ballSize,
                    decoration: BoxDecoration(
                      color: _primary,
                      shape: BoxShape.circle,

                      border: Border.all(
                        color: Colors.white,
                        width: 4,
                      ),

                      boxShadow: [
                        BoxShadow(
                          color: _primary.withValues(alpha: 0.28),
                          blurRadius: 13,
                          spreadRadius: 1,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),

                    // أيقونة التبويب المحدد.
                    child: Center(
                      child: AnimatedSwitcher(
                        duration: const Duration(
                          milliseconds: 200,
                        ),
                        transitionBuilder: (child, animation) {
                          return ScaleTransition(
                            scale: animation,
                            child: FadeTransition(
                              opacity: animation,
                              child: child,
                            ),
                          );
                        },
                        child: Icon(
                          _activeIcon(index),
                          key: ValueKey(index),
                          color: Colors.white,
                          size: 23,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }


  Widget _navItem({
    required IconData icon,
    required String label,
    required int itemIndex,
  }) {
    final active = index == itemIndex;

    return Expanded(
      child: InkWell(
        onTap: () => _changeTab(itemIndex),
        borderRadius: BorderRadius.circular(20),
        splashColor: _primary.withValues(alpha: 0.08),
        highlightColor: Colors.transparent,

        child: SizedBox(
          height: _barHeight,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [

              SizedBox(
                height: 40,
                child: Center(
                  child: active
                      ? const SizedBox(
                    width: 40,
                    height: 40,
                  )
                      : Icon(
                    icon,
                    size: 20,
                    color: _ink,
                  ),
                ),
              ),

              // مسافة موحدة بين الأيقونة والاسم.
              const SizedBox(height: 3),

              // اسم التبويب.
              SizedBox(
                height: 14,
                child: Center(
                  child: AnimatedDefaultTextStyle(
                    duration: const Duration(
                      milliseconds: 200,
                    ),
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: active ? 10 : 9,
                      height: 1,
                      color: active ? _primary : _muted,
                      fontWeight: active
                          ? FontWeight.w900
                          : FontWeight.w500,
                    ),
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }



  IconData _activeIcon(int i) {
    switch (i) {
      case 0:
        return Icons.home_rounded;

      case 1:
        return Icons.medical_services_rounded;

      case 2:
        return Icons.calendar_month_rounded;

      case 3:
        return Icons.confirmation_number_rounded;

      case 4:
        return Icons.person_rounded;

      default:
        return Icons.home_rounded;
    }
  }
}
