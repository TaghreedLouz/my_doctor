
import 'package:flutter/material.dart';

import '../models/api_item.dart';
import '../utils/app_colors.dart';

class MedicalCard extends StatelessWidget {
  const MedicalCard({
    super.key,
    required this.item,
    this.onTap,
    this.doctor = false,
  });

  final ApiItem item;
  final VoidCallback? onTap;
  final bool doctor;

  @override
  Widget build(BuildContext context) {
    final ratingInfo = _readRatingInfo();

    final duration = _durationLabel(
      item.raw['duration_label'] ?? item.raw['duration'],
    );

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: AppColors.line.withValues(alpha: .78),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: .035),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(19),
        child: InkWell(
          borderRadius: BorderRadius.circular(19),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: SizedBox(
                    width: 82,
                    height: 82,
                    child: item.image.isNotEmpty
                        ? Image.network(
                      item.image,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        debugPrint('Image URL: ${item.image}');
                        debugPrint('Image loading error: $error');
                        return _placeholder();
                      },
                    )
                        : _placeholder(),
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: AppColors.ink,
                          height: 1.25,
                        ),
                      ),

                      if (item.subtitle.trim().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            item.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 11,
                            ),
                          ),
                        ),

                      if (item.description.trim().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            item.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 11,
                              height: 1.4,
                            ),
                          ),
                        ),

                      const SizedBox(height: 7),

                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (item.price.trim().isNotEmpty)
                            Text(
                              item.price,
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w900,
                                fontSize: 12,
                              ),
                            ),

                          // عرض التقييم بعد استخراج قيمته الفعلية
                          // من استجابة الـ API، دون عرض الكائن كاملًا.
                          if (ratingInfo != null)
                            _buildRating(ratingInfo),

                          if (duration != null)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.schedule_rounded,
                                  color: AppColors.muted,
                                  size: 13,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  duration,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 4),

                // سهم التفاصيل مناسب لاتجاه الواجهة العربية RTL.
                const Icon(
                  Icons.arrow_forward_ios,
                  color: AppColors.muted,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// قراءة التقييم من أكثر من شكل محتمل للاستجابة.
  ///
  /// مثال:
  /// rating: {
  ///   average: 4.8,
  ///   count: 12
  /// }
  ///
  /// أو:
  /// rating: 4.8
  ///
  /// عند count = 0 لا نعرض التقييم على أنه تقييم حقيقي.
  _RatingInfo? _readRatingInfo() {
    final rawRating = item.raw['rating'];

    dynamic ratingValue;
    dynamic ratingCount;

    if (rawRating is Map) {
      final ratingMap = Map<String, dynamic>.from(rawRating);

      ratingValue = ratingMap['average'] ??
          ratingMap['avg'] ??
          ratingMap['value'] ??
          ratingMap['score'] ??
          ratingMap['rating'];

      ratingCount = ratingMap['count'] ??
          ratingMap['reviews_count'] ??
          ratingMap['reviewsCount'];
    } else {
      ratingValue = rawRating ??
          item.raw['average_rating'] ??
          item.raw['rating_average'] ??
          item.raw['average'] ??
          item.raw['score'];

      ratingCount = item.raw['rating_count'] ??
          item.raw['reviews_count'] ??
          item.raw['reviewsCount'];
    }

    // دعم حالة وجود بيانات التقييم داخل كائن متداخل.
    if (ratingValue is Map) {
      final nestedRating = Map<String, dynamic>.from(ratingValue);

      ratingCount ??= nestedRating['count'] ??
          nestedRating['reviews_count'] ??
          nestedRating['reviewsCount'];

      ratingValue = nestedRating['average'] ??
          nestedRating['avg'] ??
          nestedRating['value'] ??
          nestedRating['score'] ??
          nestedRating['rating'];
    }

    final score = _toDouble(ratingValue);
    final count = _toInt(ratingCount);

    // لا تعرض 0.0 باعتباره تقييمًا فعليًا.
    if ((score != null && score <= 0) ||
        (count != null && count <= 0)) {
      return const _RatingInfo.noReviews();
    }

    // إذا لم يرسل الخادم تقييمًا قابلًا للقراءة، لا نخمن قيمته.
    if (score == null || !score.isFinite) {
      return null;
    }

    return _RatingInfo(
      score: score,
      count: count,
    );
  }

  /// تحويل الرقم القادم من JSON إلى double بأمان.
  double? _toDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }

    if (value is String) {
      final normalized = value.trim().replaceAll(',', '.');

      if (normalized.isEmpty) {
        return null;
      }

      return double.tryParse(normalized);
    }

    return null;
  }

  /// تحويل عدد التقييمات إلى int.
  int? _toInt(dynamic value) {
    if (value is int) {
      return value;
    }

    if (value is num) {
      if (!value.isFinite) {
        return null;
      }

      return value.toInt();
    }

    if (value is String) {
      return int.tryParse(value.trim());
    }

    return null;
  }

  /// تنسيق المدة دون عرض Map أو بيانات JSON الخام.
  String? _durationLabel(dynamic value) {
    if (value == null) {
      return null;
    }

    if (value is Map) {
      final label = value['label'] ??
          value['formatted'] ??
          value['duration_label'];

      if (label != null && label.toString().trim().isNotEmpty) {
        return label.toString().trim();
      }

      final minutes = value['minutes'] ?? value['duration'];

      if (minutes is num) {
        final formatted = minutes % 1 == 0
            ? minutes.toInt().toString()
            : minutes.toString();

        return '$formatted دقيقة';
      }

      if (minutes != null && minutes.toString().trim().isNotEmpty) {
        return minutes.toString().trim();
      }

      return null;
    }

    if (value is num) {
      final formatted = value % 1 == 0
          ? value.toInt().toString()
          : value.toString();

      return '$formatted دقيقة';
    }

    final text = value.toString().trim();

    return text.isEmpty ? null : text;
  }

  /// واجهة التقييم:
  /// - تقييم موجود: نجمة ومتوسط التقييم.
  /// - لا توجد تقييمات: رسالة عربية واضحة.
  Widget _buildRating(_RatingInfo ratingInfo) {
    if (ratingInfo.hasNoReviews) {
      return const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.star_outline_rounded,
            color: AppColors.muted,
            size: 15,
          ),
          SizedBox(width: 3),
          Text(
            'لا توجد تقييمات',
            style: TextStyle(
              fontSize: 10,
              color: AppColors.muted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.star_rounded,
          color: AppColors.gold,
          size: 15,
        ),
        const SizedBox(width: 2),
        Text(
          ratingInfo.score!.toStringAsFixed(1),
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.ink,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _placeholder() {
    return Container(
      color: AppColors.palePink,
      alignment: Alignment.center,
      child: Icon(
        doctor
            ? Icons.person_outline_rounded
            : Icons.medical_services_outlined,
        size: 31,
        color: AppColors.primary,
      ),
    );
  }
}

/// نموذج داخلي صغير لعرض التقييم دون الاعتماد على toString للبيانات.
class _RatingInfo {
  const _RatingInfo({
    required this.score,
    this.count,
  }) : hasNoReviews = false;

  const _RatingInfo.noReviews()
      : score = null,
        count = 0,
        hasNoReviews = true;

  final double? score;
  final int? count;
  final bool hasNoReviews;
}
