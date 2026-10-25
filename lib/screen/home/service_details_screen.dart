import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../api/api_settings.dart';
import '../../models/api_item.dart';
import '../../utils/app_colors.dart';
import '../../widget/states.dart';
import '../booking/booking_screen.dart';

class ServiceDetailsScreen extends StatefulWidget {
  const ServiceDetailsScreen({super.key, required this.item});
  final ApiItem item;
  @override State<ServiceDetailsScreen> createState() => _ServiceDetailsScreenState();
}
class _ServiceDetailsScreenState extends State<ServiceDetailsScreen> {
  late ApiItem item = widget.item;
  bool loading = true;
  String error = '';
  List<Map<String, dynamic>> reviews = [];
  @override void initState() { super.initState(); load(); }
  Map<String, dynamic> _payload(dynamic value) {
    var v = value;
    for (var i = 0; i < 3; i++) { if (v is Map && v.containsKey('data')) v = v['data']; else break; }
    return v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
  }
  Future<void> load() async {
    if (widget.item.id == null) { if (mounted) setState(() { loading = false; error = 'معرّف الخدمة غير متوفر من الخادم.'; }); return; }
    if (mounted) setState(() { loading = true; error = ''; });
    try {
      final response = await ApiClient.instance.get(ApiSettings.serviceDetails(widget.item.id), authenticated: false);
      final data = _payload(response['data']);
      if (data.isNotEmpty && mounted) setState(() => item = ApiItem.fromJson({...widget.item.raw, ...data}));
      try {
        final reviewResponse = await ApiClient.instance.get(ApiSettings.serviceReviews(widget.item.id), authenticated: false);
        dynamic rawReviews = reviewResponse['data'];
        for (var i = 0; i < 3; i++) { if (rawReviews is Map) rawReviews = rawReviews['data'] ?? rawReviews['reviews'] ?? rawReviews['items']; else break; }
        if (rawReviews is List && mounted) reviews = rawReviews.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      } catch (_) { /* Service details remain usable if reviews are unavailable. */ }
    } catch (e) { if (mounted) setState(() => error = e.toString().replaceFirst('Exception: ', '')); }
    if (mounted) setState(() => loading = false);
  }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('تفاصيل الخدمة'), actions: [IconButton(onPressed: load, icon: const Icon(Icons.refresh_rounded))]),
    body: loading && item.raw.isEmpty ? const LoadingState(label: 'جاري تحميل تفاصيل الخدمة...') : ListView(padding: const EdgeInsets.fromLTRB(18, 12, 18, 28), children: [
      ClipRRect(borderRadius: BorderRadius.circular(24), child: SizedBox(height: 220, child: item.image.isNotEmpty ? Image.network(item.image, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _photoFallback()) : _photoFallback())),
      const SizedBox(height: 20),
      Text(item.name, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900, color: AppColors.ink)),
      if (item.subtitle.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 7), child: Text(item.subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 13))),
      if (item.price.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 13), child: Text(item.price, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.primary))),
      const SizedBox(height: 16),
      Text(item.description.isEmpty ? 'تفاصيل الخدمة ومعلومات الموعد كما يوفرها المركز.' : item.description, style: const TextStyle(height: 1.8, color: AppColors.ink)),
      if (reviews.isNotEmpty) ...[
        const SizedBox(height: 24), const Text('تقييمات الخدمة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.ink)), const SizedBox(height: 8),
        ...reviews.take(5).map((review) => Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Expanded(child: Text('${review['customer_name'] ?? review['name'] ?? 'مراجع'}', style: const TextStyle(fontWeight: FontWeight.w800))), Text('★ ${review['rating'] ?? '—'}', style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.bold))]), if ('${review['comment'] ?? review['review'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('${review['comment'] ?? review['review']}', style: const TextStyle(height: 1.6, color: AppColors.muted))), if ('${review['reply'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text('رد المنشأة: ${review['reply']}', style: const TextStyle(color: AppColors.primary, fontSize: 12)))])))),
      ],
      if (error.isNotEmpty) ...[const SizedBox(height: 14), ErrorState(message: error, onRetry: load)],
      const SizedBox(height: 24),
      FilledButton.icon(onPressed: item.id == null ? null : () {
        Get.to(() => BookingScreen(service: item));
      }, icon: const Icon(Icons.calendar_month_rounded), label: const Text('اختيار موعد')),
    ]),
  );
  Widget _photoFallback() => Container(color: AppColors.palePink, child: const Center(child: Icon(Icons.medical_services_outlined, color: AppColors.primary, size: 72)));
}
