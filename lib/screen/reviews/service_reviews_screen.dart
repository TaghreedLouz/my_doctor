import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../api/api_client.dart';
import '../../api/api_settings.dart';
import '../../utils/app_colors.dart';

class ServiceReviewsScreen extends StatefulWidget {
  const ServiceReviewsScreen({
    super.key,
    required this.serviceId,
    required this.serviceName,
    this.initialReviews = const <Map<String, dynamic>>[],
  });

  final dynamic serviceId;
  final String serviceName;
  final List<Map<String, dynamic>> initialReviews;

  @override
  State<ServiceReviewsScreen> createState() => _ServiceReviewsScreenState();
}

class _ServiceReviewsScreenState extends State<ServiceReviewsScreen> {
  late List<Map<String, dynamic>> reviews = List.of(widget.initialReviews);
  bool loading = false;
  String error = '';

  @override
  void initState() {
    super.initState();
    loadReviews();
  }

  List<Map<String, dynamic>> _unwrapList(dynamic value) {
    var current = value;
    for (var i = 0; i < 5; i++) {
      if (current is List) break;
      if (current is! Map) return <Map<String, dynamic>>[];
      final map = Map<String, dynamic>.from(current);
      dynamic next;
      for (final key in const ['data', 'reviews', 'items', 'results']) {
        if (map[key] != null) { next = map[key]; break; }
      }
      if (next == null) return <Map<String, dynamic>>[];
      current = next;
    }
    if (current is! List) return <Map<String, dynamic>>[];
    return current.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<void> loadReviews() async {
    if (widget.serviceId == null) {
      setState(() => error = 'معرّف الخدمة غير متوفر.');
      return;
    }
    setState(() { loading = true; error = ''; });
    try {
      final response = await ApiClient.instance.get(
        ApiSettings.serviceReviews(widget.serviceId),
        authenticated: false,
      );
      final loaded = _unwrapList(response['data']);
      if (!mounted) return;
      setState(() {
        reviews = loaded;
        if (loaded.isEmpty) error = '';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (reviews.isEmpty) error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  String _value(Map<String, dynamic> review, List<String> keys, {String fallback = ''}) {
    for (final key in keys) {
      final value = review[key];
      if (value != null && '$value'.trim().isNotEmpty && '$value' != 'null') return '$value'.trim();
    }
    return fallback;
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.ink,
          elevation: 0,
          title: const Text('تقييمات الخدمة', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
          leading: IconButton(onPressed: Get.back, icon: const Icon(Icons.arrow_back_ios_new_rounded)),
          actions: [IconButton(onPressed: loadReviews, tooltip: 'تحديث', icon: const Icon(Icons.refresh_rounded))],
        ),
        body: RefreshIndicator(
          color: AppColors.action,
          onRefresh: loadReviews,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(17),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.line)),
                child: Row(children: [
                  Container(width: 45, height: 45, decoration: BoxDecoration(color: AppColors.peach, borderRadius: BorderRadius.circular(15)), child: const Icon(Icons.medical_services_outlined, color: AppColors.action)),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(widget.serviceName, style: const TextStyle(color: AppColors.ink, fontSize: 15, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 4),
                    Text('${reviews.length} تقييم', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                  ])),
                ]),
              ),
              const SizedBox(height: 14),
              if (loading) const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator(color: AppColors.action))),
              if (error.isNotEmpty) Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)), child: Column(children: [Text(error, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)), TextButton.icon(onPressed: loadReviews, icon: const Icon(Icons.refresh_rounded), label: const Text('إعادة المحاولة'))])),
              if (!loading && error.isEmpty && reviews.isEmpty) const Padding(padding: EdgeInsets.only(top: 45), child: Column(children: [Icon(Icons.rate_review_outlined, size: 48, color: AppColors.muted), SizedBox(height: 12), Text('لا توجد تقييمات لهذه الخدمة حتى الآن.', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700))])),
              ...reviews.map((review) {
                final name = _value(review, ['customer_name', 'user_name', 'name', 'author'], fallback: 'مراجع');
                final comment = _value(review, ['comment', 'review', 'body', 'content', 'message'], fallback: 'لم يضف المراجع تعليقًا.');
                final rating = _value(review, ['rating', 'stars', 'score'], fallback: '—');
                final date = _value(review, ['created_at_label', 'date_label', 'created_at', 'date']);
                final reply = _value(review, ['reply', 'owner_reply', 'response']);
                return Container(
                  margin: const EdgeInsets.only(bottom: 11), padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(19), border: Border.all(color: AppColors.line)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [Container(width: 38, height: 38, decoration: BoxDecoration(color: AppColors.peach, borderRadius: BorderRadius.circular(13)), child: const Icon(Icons.person_outline_rounded, color: AppColors.action)), const SizedBox(width: 9), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(name, style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w900)), if (date.isNotEmpty) Text(date, style: const TextStyle(color: AppColors.muted, fontSize: 10))])), const Icon(Icons.star_rounded, color: AppColors.gold, size: 18), const SizedBox(width: 3), Text(rating, style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w900))]),
                    const SizedBox(height: 12), Text(comment, style: const TextStyle(color: AppColors.ink, height: 1.7, fontSize: 13)),
                    if (reply.isNotEmpty) ...[const SizedBox(height: 10), Container(width: double.infinity, padding: const EdgeInsets.all(11), decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(12)), child: Text('رد المنشأة: $reply', style: const TextStyle(color: AppColors.action, height: 1.6, fontSize: 12)))],
                  ]),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
