import 'package:flutter/material.dart';
import '../../api/api_client.dart';
import '../../api/api_settings.dart';
import '../../preferences/user_getstorage.dart';
import '../../utils/app_colors.dart';
import '../../widget/states.dart';
import '../auth/login_screen.dart';
import '../booking/booking_details_screen.dart';
import 'package:get/get.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override State<NotificationsScreen> createState() => _NotificationsScreenState();
}
class _NotificationsScreenState extends State<NotificationsScreen> {
  bool loading = true; String error = ''; List<Map<String, dynamic>> items = [];
  @override void initState() { super.initState(); load(); }
  Future<void> load() async {
    if (!UserGetStorage().isLoggedIn) { if (mounted) setState(() { loading = false; error = 'login'; }); return; }
    setState(() { loading = true; error = ''; });
    try {
      final r = await ApiClient.instance.get(ApiSettings.notifications, authenticated: true); final d = r['data'];
      final list = d is List ? d : d is Map ? (d['data'] ?? d['items'] ?? d['notifications']) : null;
      items = list is List ? list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : [];
    } catch (e) { error = e.toString().replaceFirst('Exception: ', ''); }
    if (mounted) setState(() => loading = false);
  }
  Future<void> readAll() async {
    try { await ApiClient.instance.post('${ApiSettings.notifications}/read-all'); await load(); }
    catch (e) { Get.snackbar('تعذر تحديث الإشعارات', e.toString().replaceFirst('Exception: ', '')); }
  }
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('الإشعارات'), actions: [TextButton(onPressed: items.isEmpty ? null : readAll, child: const Text('تعليم الكل كمقروء'))]),
    body: loading ? const LoadingState() : error == 'login' ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.lock_outline, size: 50, color: AppColors.primary), const SizedBox(height: 12), const Text('سجّلي الدخول لعرض إشعاراتك'), const SizedBox(height: 12), FilledButton(onPressed: () => Get.to(() => LoginScreen(onAuthenticated: load)), child: const Text('تسجيل الدخول'))])) : error.isNotEmpty ? ErrorState(message: error, onRetry: load) : items.isEmpty ? const _EmptyNotifications() : RefreshIndicator(onRefresh: load, child: ListView.separated(padding: const EdgeInsets.all(16), itemCount: items.length, separatorBuilder: (_, __) => const SizedBox(height: 9), itemBuilder: (_, i) {
      final n = items[i]; final title = '${n['title'] ?? n['subject'] ?? n['type_label'] ?? 'إشعار جديد'}';
      final body = '${n['body'] ?? n['message'] ?? n['description'] ?? ''}';
      final read = n['read_at'] != null || n['is_read'] == true || n['read'] == true;
      final destination = '${n['url'] ?? ''}';
      final bookingMatch = RegExp(r'^/?bookings/([^/?#]+)$').firstMatch(destination);
      return Material(color: read ? Colors.white : AppColors.palePink, borderRadius: BorderRadius.circular(18), child: InkWell(borderRadius: BorderRadius.circular(18), onTap: bookingMatch == null ? null : () => Get.to(() => BookingDetailsScreen(bookingId: bookingMatch.group(1)!)), child: Padding(padding: const EdgeInsets.all(16), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Container(width: 42, height: 42, decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: .12), shape: BoxShape.circle), child: const Icon(Icons.notifications_active_outlined, color: AppColors.primary)), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text(title, textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink)), if (body.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 5), child: Text(body, textAlign: TextAlign.right, style: const TextStyle(color: AppColors.muted, height: 1.5))), const SizedBox(height: 6), Text('${n['created_at'] ?? n['time_ago'] ?? ''}', style: const TextStyle(fontSize: 11, color: AppColors.muted)), if (bookingMatch != null) const Padding(padding: EdgeInsets.only(top: 6), child: Text('عرض تفاصيل الحجز', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 11))) ]))]))));
    })));
}
class _EmptyNotifications extends StatelessWidget { const _EmptyNotifications(); @override Widget build(BuildContext context) => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Container(width: 84, height: 84, decoration: const BoxDecoration(color: AppColors.palePink, shape: BoxShape.circle), child: const Icon(Icons.notifications_none_rounded, size: 40, color: AppColors.primary)), const SizedBox(height: 14), const Text('لا توجد إشعارات حاليًا', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.ink)), const SizedBox(height: 6), const Text('ستظهر هنا تحديثات حجوزاتك ودورك', style: TextStyle(color: AppColors.muted))])); }
