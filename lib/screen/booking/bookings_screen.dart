import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../getx_controller/booking_getx_controller.dart';
import '../../getx_controller/auth_getx_controller.dart';
import '../../preferences/user_getstorage.dart';
import '../../utils/app_colors.dart';
import '../../widget/medical_card.dart';
import '../../widget/states.dart';
import '../auth/login_screen.dart';
import 'booking_details_screen.dart';

class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key});
  @override State<BookingsScreen> createState() => _BookingsScreenState();
}
class _BookingsScreenState extends State<BookingsScreen> {
  String scope = 'upcoming';
  @override void initState() { super.initState(); if (UserGetStorage().isLoggedIn) Get.find<BookingGetxController>().fetchBookings(); }
  @override Widget build(BuildContext context) {
    final c = Get.find<BookingGetxController>();
    final auth = Get.find<AuthGetxController>();
    return Obx(() {
      // Reading the Rx user makes this screen react when login completes.
      auth.user.value;
      if (!auth.loggedIn) return Scaffold(appBar: AppBar(title: const Text('حجوزاتي')), body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 86, height: 86, decoration: const BoxDecoration(color: AppColors.palePink, shape: BoxShape.circle), child: const Icon(Icons.calendar_month_rounded, size: 40, color: AppColors.primary)), const SizedBox(height: 14), const Text('حجوزاتك في مكان واحد', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)), const SizedBox(height: 8), const Text('سجّلي الدخول لمشاهدة المواعيد وإدارتها.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)), const SizedBox(height: 16), FilledButton(onPressed: () => Get.to(() => LoginScreen(onAuthenticated: () => c.fetchBookings(scope: scope))), child: const Text('تسجيل الدخول')),
      ]))));
      return Scaffold(appBar: AppBar(title: const Text('حجوزاتي'), actions: [IconButton(onPressed: () => c.fetchBookings(scope: scope), icon: const Icon(Icons.refresh_rounded))]),
        body: Column(children: [
          Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 6), child: SegmentedButton<String>(segments: const [ButtonSegment(value: 'upcoming', label: Text('القادمة'), icon: Icon(Icons.event_available_outlined)), ButtonSegment(value: 'past', label: Text('السابقة'), icon: Icon(Icons.history_rounded))], selected: {scope}, onSelectionChanged: (v) { setState(() => scope = v.first); c.fetchBookings(scope: scope); })),
          Expanded(child: Obx(() {
            if (c.loading.value && c.bookings.isEmpty) return const LoadingState(label: 'جاري تحميل حجوزاتك...');
            if (c.error.isNotEmpty && c.bookings.isEmpty) return ErrorState(message: c.error.value, onRetry: () => c.fetchBookings(scope: scope));
            if (c.bookings.isEmpty) return const _NoBookings();
            return RefreshIndicator(onRefresh: () => c.fetchBookings(scope: scope), child: ListView.separated(padding: const EdgeInsets.all(16), itemCount: c.bookings.length, separatorBuilder: (_, __) => const SizedBox(height: 9), itemBuilder: (_, i) {
              final booking = c.bookings[i];
              return MedicalCard(item: booking, onTap: () {
                final id = booking.raw['id'];
                if (id == null) { Get.snackbar('تعذر فتح الحجز', 'لم يرجع الخادم رقم الحجز.'); return; }
                Get.to(() => BookingDetailsScreen(bookingId: id));
              });
            }));
          })),
        ]));
    });
  }
}
class _NoBookings extends StatelessWidget {
  const _NoBookings();
  @override Widget build(BuildContext context) => Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [Container(width: 82, height: 82, decoration: const BoxDecoration(color: AppColors.palePink, shape: BoxShape.circle), child: const Icon(Icons.calendar_month_rounded, size: 38, color: AppColors.primary)), const SizedBox(height: 14), const Text('لا توجد حجوزات في هذا القسم', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.ink)), const SizedBox(height: 8), const Text('ستظهر حجوزاتك هنا بعد تأكيدها من الخادم.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)), ])));
}
