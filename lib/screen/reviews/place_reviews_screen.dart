import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../getx_controller/home_getx_controller.dart';
import '../../utils/app_colors.dart';

class PlaceReviewsScreen extends StatelessWidget {
  const PlaceReviewsScreen({super.key});

  String _value(Map<String, dynamic> raw, List<String> keys, {String fallback = ''}) {
    for (final key in keys) {
      final value = raw[key];
      if (value != null && '$value'.trim().isNotEmpty && '$value' != 'null') return '$value'.trim();
    }
    return fallback;
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<HomeGetxController>();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.ink,
          elevation: 0,
          title: const Text('تقييمات المنشأة', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
          leading: IconButton(onPressed: Get.back, icon: const Icon(Icons.arrow_back_ios_new_rounded)),
          actions: [IconButton(onPressed: controller.fetchHome, tooltip: 'تحديث', icon: const Icon(Icons.refresh_rounded))],
        ),
        body: Obx(() {
          final reviews = controller.reviews.toList();
          return RefreshIndicator(
            color: AppColors.action,
            onRefresh: controller.fetchHome,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.line)),
                  child: Row(children: [Container(width: 48, height: 48, decoration: BoxDecoration(color: AppColors.peach, borderRadius: BorderRadius.circular(15)), child: const Icon(Icons.local_hospital_outlined, color: AppColors.action, size: 25)), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('آراء زوار المنشأة', style: TextStyle(color: AppColors.ink, fontWeight: FontWeight.w900, fontSize: 15)), const SizedBox(height: 4), Text('${reviews.length} تقييم متاح', style: const TextStyle(color: AppColors.muted, fontSize: 12))]))]),
                ),
                const SizedBox(height: 14),
                if (reviews.isEmpty) const Padding(padding: EdgeInsets.only(top: 48), child: Column(children: [Icon(Icons.rate_review_outlined, size: 48, color: AppColors.muted), SizedBox(height: 12), Text('لا توجد تقييمات للمنشأة حاليًا.', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700)), SizedBox(height: 5), Text('اسحبي للأسفل لتحديث البيانات.', style: TextStyle(color: AppColors.muted, fontSize: 11))])),
                ...reviews.map((review) {
                  final raw = Map<String, dynamic>.from(review.raw);
                  final name = _value(raw, ['customer_name', 'user_name', 'name', 'author'], fallback: review.name.isEmpty ? 'مراجع' : review.name);
                  final comment = _value(raw, ['comment', 'review', 'body', 'content', 'message', 'description'], fallback: review.description.isEmpty ? 'لم يضف المراجع تعليقًا.' : review.description);
                  final rating = _value(raw, ['rating', 'stars', 'score'], fallback: '—');
                  final date = _value(raw, ['created_at_label', 'date_label', 'created_at', 'date']);
                  return Container(
                    margin: const EdgeInsets.only(bottom: 11), padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(19), border: Border.all(color: AppColors.line)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [Container(width: 38, height: 38, decoration: BoxDecoration(color: AppColors.peach, borderRadius: BorderRadius.circular(13)), child: const Icon(Icons.person_outline_rounded, color: AppColors.action)), const SizedBox(width: 9), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(name, style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w900)), if (date.isNotEmpty) Text(date, style: const TextStyle(color: AppColors.muted, fontSize: 10))])), const Icon(Icons.star_rounded, color: AppColors.gold, size: 18), const SizedBox(width: 3), Text(rating, style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w900))]),
                      const SizedBox(height: 12), Text(comment, style: const TextStyle(color: AppColors.ink, height: 1.7, fontSize: 13)),
                    ]),
                  );
                }),
              ],
            ),
          );
        }),
      ),
    );
  }
}
