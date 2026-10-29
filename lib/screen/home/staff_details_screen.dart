
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../api/api_client.dart';
import '../../api/api_settings.dart';
import '../../models/api_item.dart';
import '../../utils/app_colors.dart';
import '../../widget/medical_card.dart';
import '../../widget/states.dart';
import 'service_details_screen.dart';

class StaffDetailsScreen extends StatefulWidget {
  const StaffDetailsScreen({
    super.key,
    required this.staff,
  });

  final ApiItem staff;

  @override
  State<StaffDetailsScreen> createState() => _StaffDetailsScreenState();
}

class _StaffDetailsScreenState extends State<StaffDetailsScreen> {
  bool loading = true;
  String error = '';

  Map<String, dynamic> data = {};
  List<ApiItem> services = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    if (widget.staff.id == null) {
      if (!mounted) return;

      setState(() {
        loading = false;
        error = 'معرّف الطبيب غير متوفر.';
      });
      return;
    }

    if (!mounted) return;

    setState(() {
      loading = true;
      error = '';
    });

    try {
      final response = await ApiClient.instance.get(
        ApiSettings.staffDetails(widget.staff.id),
        authenticated: false,
      );

      dynamic responseData = response['data'];

      // التعامل مع استجابة مغلفة داخل data مرة أخرى.
      if (responseData is Map && responseData['data'] is Map) {
        responseData = responseData['data'];
      }

      data = responseData is Map
          ? Map<String, dynamic>.from(responseData)
          : <String, dynamic>{};

      final rawServices = data['services'];

      final List<dynamic> serviceList = rawServices is List
          ? rawServices
          : rawServices is Map && rawServices['data'] is List
          ? rawServices['data'] as List
          : <dynamic>[];

      services = serviceList
          .whereType<Map>()
          .map(
            (service) => ApiItem.fromJson(
          Map<String, dynamic>.from(service),
        ),
      )
          .toList();
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
    }

    if (!mounted) return;

    setState(() {
      loading = false;
    });
  }

  // استخراج متوسط التقييم وعدد التقييمات بدل طباعة كائن JSON.
  Widget? _buildRatingWidget() {
    final dynamic rawRating =
        data['rating'] ?? widget.staff.raw['rating'];

    dynamic averageValue;
    dynamic countValue;

    if (rawRating is Map) {
      // الشكل المستخدم في الاستجابة:
      // rating: { average: 4.8, count: 12 }
      averageValue = rawRating['average'] ??
          rawRating['avg'] ??
          rawRating['value'] ??
          rawRating['score'];

      countValue = rawRating['count'] ??
          rawRating['reviews_count'] ??
          rawRating['reviewsCount'] ??
          rawRating['review_count'];
    } else {
      // دعم الحقول البديلة إذا أعادها الخادم منفصلة.
      averageValue = rawRating ??
          data['average_rating'] ??
          data['rating_average'] ??
          data['average'] ??
          widget.staff.raw['average_rating'] ??
          widget.staff.raw['rating_average'];

      countValue = data['rating_count'] ??
          data['reviews_count'] ??
          data['reviewsCount'] ??
          widget.staff.raw['rating_count'] ??
          widget.staff.raw['reviews_count'];
    }

    // دعم وجود بيانات إضافية داخل قيمة التقييم نفسها.
    if (averageValue is Map) {
      final nestedRating = averageValue;

      countValue ??= nestedRating['count'] ??
          nestedRating['reviews_count'];

      averageValue = nestedRating['average'] ??
          nestedRating['avg'] ??
          nestedRating['value'] ??
          nestedRating['score'];
    }

    final double? average = _toDouble(averageValue);
    final int? count = _toInt(countValue);

    // لا نعتبر المتوسط صفرًا تقييمًا حقيقيًا.
    if ((count != null && count <= 0) ||
        (average != null &&
            average <= 0 &&
            (count == null || count <= 0))) {
      return _ratingLabel(
        icon: Icons.star_outline_rounded,
        label: 'لا توجد تقييمات',
        color: AppColors.muted,
      );
    }

    // لا نخترع تقييمًا في حال عدم وجود بيانات قابلة للقراءة.
    if (average == null && count == null) {
      return null;
    }

    // إذا توفر العدد فقط، نعرضه دون اختلاق متوسط.
    if (average == null || average <= 0) {
      if (count != null && count > 0) {
        return _ratingLabel(
          icon: Icons.star_outline_rounded,
          label: '$count تقييم',
          color: AppColors.muted,
        );
      }

      return null;
    }

    // عرض التقييم الفعلي، وعدد التقييمات إن توفر.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.star_rounded,
            color: Color(0xFFB77A21),
            size: 19,
          ),
          const SizedBox(width: 4),
          Text(
            average.toStringAsFixed(1),
            style: const TextStyle(
              color: Color(0xFFB77A21),
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          if (count != null && count > 0) ...[
            const SizedBox(width: 6),
            Text(
              '($count تقييم)',
              style: const TextStyle(
                color: AppColors.muted,
                fontWeight: FontWeight.w500,
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _ratingLabel({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          icon,
          size: 17,
          color: color,
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  double? _toDouble(dynamic value) {
    if (value is num) {
      final result = value.toDouble();

      return result.isFinite ? result : null;
    }

    if (value is String) {
      return double.tryParse(
        value.trim().replaceAll(',', '.'),
      );
    }

    return null;
  }

  int? _toInt(dynamic value) {
    if (value is int) {
      return value;
    }

    if (value is num && value.isFinite) {
      return value.toInt();
    }

    if (value is String) {
      return int.tryParse(value.trim());
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    final name = '${data['name'] ?? widget.staff.name}';

    final bio = '${data['bio'] ?? data['description'] ?? widget.staff.description}';

    final avatar = '${data['avatar_url'] ?? data['photo_url'] ?? widget.staff.image}';

    final specialty = '${data['specialty'] ?? widget.staff.subtitle}'.trim();

    final ratingWidget = _buildRatingWidget();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('الملف المهني'),
        actions: [
          IconButton(
            onPressed: loading ? null : load,
            tooltip: 'تحديث البيانات',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: loading
          ? const LoadingState(
        label: 'جاري تحميل الملف المهني...',
      )
          : error.isNotEmpty && data.isEmpty
          ? ErrorState(
        message: error,
        onRetry: load,
      )
          : ListView(
        padding: const EdgeInsets.all(18),
        children: [
          // بطاقة بيانات الطبيب.
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: AppColors.line,
              ),
            ),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 48,
                  backgroundColor: AppColors.palePink,
                  backgroundImage: avatar.isNotEmpty
                      ? NetworkImage(avatar)
                      : null,
                  child: avatar.isEmpty
                      ? const Icon(
                    Icons.person_rounded,
                    size: 44,
                    color: AppColors.primary,
                  )
                      : null,
                ),
                const SizedBox(height: 14),

                Text(
                  name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                  ),
                ),

                if (specialty.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text(
                      specialty,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),

                // إصلاح عرض التقييم:
                // لا نطبع Map مباشرة داخل Text.
                if (ratingWidget != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: ratingWidget,
                  ),

                if (bio.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      bio,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        height: 1.7,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          const Text(
            'الخدمات التي يقدمها',
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: AppColors.ink,
            ),
          ),

          const SizedBox(height: 10),

          if (services.isEmpty)
            const Text(
              'لم يحدد الخادم خدمات مرتبطة بهذا المختص.',
              textAlign: TextAlign.right,
              style: TextStyle(
                color: AppColors.muted,
              ),
            )
          else
            ...services.map(
                  (service) => Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: MedicalCard(
                  item: service,
                  onTap: () {
                    Get.to(
                          () => ServiceDetailsScreen(
                        item: service,
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}
