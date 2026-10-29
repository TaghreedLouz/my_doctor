import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../api/api_client.dart';
import '../../api/api_settings.dart';
import '../../getx_controller/home_getx_controller.dart';
import '../../models/api_item.dart';
import '../../utils/app_colors.dart';
import '../../widget/states.dart';
import '../booking/booking_screen.dart';
import '../reviews/service_reviews_screen.dart';
import '../reviews/place_reviews_screen.dart';
import 'staff_details_screen.dart';

class ServiceDetailsScreen extends StatefulWidget {
  const ServiceDetailsScreen({super.key, required this.item});

  final ApiItem item;

  @override
  State<ServiceDetailsScreen> createState() => _ServiceDetailsScreenState();
}

class _ServiceDetailsScreenState extends State<ServiceDetailsScreen> {
  late ApiItem item = widget.item;
  bool loading = false;
  String error = '';
  List<Map<String, dynamic>> reviews = [];
  List<ApiItem> relatedServices = [];
  List<ApiItem> serviceStaff = [];
  Map<String, dynamic> reviewMeta = {};

  @override
  void initState() {
    super.initState();
    load();
  }

  Map<String, dynamic> _unwrapMap(dynamic value) {
    var current = value;

    for (var i = 0; i < 5; i++) {
      if (current is! Map) break;

      final map = Map<String, dynamic>.from(current);
      final nested = map['data'];

      final wrapperKeys = map.keys.every(
            (key) => const {
          'data',
          'meta',
          'message',
          'success',
          'status',
        }.contains('$key'),
      );

      if (nested is Map && wrapperKeys) {
        current = nested;
      } else {
        break;
      }
    }

    return current is Map
        ? Map<String, dynamic>.from(current)
        : <String, dynamic>{};
  }

  List<Map<String, dynamic>> _unwrapList(dynamic value) {
    var current = value;

    for (var i = 0; i < 5; i++) {
      if (current is List) break;
      if (current is! Map) return <Map<String, dynamic>>[];

      final map = Map<String, dynamic>.from(current);
      dynamic next;

      for (final key in const [
        'data',
        'items',
        'results',
        'reviews',
        'related',
        'services',
        'staff',
      ]) {
        if (map[key] != null) {
          next = map[key];
          break;
        }
      }

      if (next == null) return <Map<String, dynamic>>[];

      current = next;
    }

    if (current is! List) return <Map<String, dynamic>>[];

    return current
        .whereType<Map>()
        .map((entry) => Map<String, dynamic>.from(entry))
        .toList();
  }

  Future<Map<String, dynamic>?> _safeGet(String url) async {
    try {
      return await ApiClient.instance.get(
        url,
        authenticated: false,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> load() async {
    if (widget.item.id == null) {
      if (mounted) {
        setState(() {
          loading = false;
          error = 'معرّف الخدمة غير متوفر من الخادم.';
        });
      }
      return;
    }

    if (mounted) {
      setState(() {
        loading = true;
        error = '';
      });
    }

    // تحميل تفاصيل الخدمة والتقييمات بالتوازي.
    final results = await Future.wait<Map<String, dynamic>?>([
      _safeGet(ApiSettings.serviceDetails(widget.item.id!)),
      _safeGet(ApiSettings.serviceReviews(widget.item.id!)),
    ]);

    final detailsResponse = results[0];
    final reviewsResponse = results[1];

    if (detailsResponse != null) {
      final payload = _unwrapMap(detailsResponse['data']);

      if (payload.isNotEmpty) {
        final nestedService = payload['service'];

        final serviceMap = nestedService is Map
            ? Map<String, dynamic>.from(nestedService)
            : <String, dynamic>{};

        final merged = <String, dynamic>{
          ...widget.item.raw,
          ...payload,
          ...serviceMap,
          'related': payload['related'] ??
              serviceMap['related'] ??
              widget.item.raw['related'],
          'staff': payload['staff'] ??
              serviceMap['staff'] ??
              widget.item.raw['staff'],
        };

        final updatedItem = ApiItem.fromJson(merged);

        final relatedRaw = payload['related'] ??
            serviceMap['related'] ??
            merged['related'];

        final staffRaw =
            payload['staff'] ?? serviceMap['staff'] ?? merged['staff'];

        if (mounted) {
          setState(() {
            item = updatedItem;

            relatedServices = _unwrapList(relatedRaw)
                .map(ApiItem.fromJson)
                .where(
                  (service) =>
              service.id != null &&
                  '${service.id}' != '${updatedItem.id}',
            )
                .toList();

            serviceStaff = _unwrapList(staffRaw)
                .map(ApiItem.fromJson)
                .where((staff) => staff.id != null)
                .toList();
          });
        }
      }
    } else if (mounted) {
      setState(() {
        error =
        'تعذّر تحميل تفاصيل الخدمة من الخادم. يمكنكِ متابعة المعلومات المتاحة وإعادة المحاولة.';
      });
    }

    if (reviewsResponse != null) {
      final rawReviews = reviewsResponse['data'];
      final parsedReviews = _unwrapList(rawReviews);
      final meta = reviewsResponse['meta'];

      if (mounted) {
        setState(() {
          reviews = parsedReviews;
          reviewMeta = meta is Map
              ? Map<String, dynamic>.from(meta)
              : {};
        });
      }
    }

    // استخدام الخدمات الموجودة مسبقًا إذا لم يرجع الخادم خدمات مرتبطة.
    if (relatedServices.isEmpty &&
        Get.isRegistered<HomeGetxController>()) {
      final home = Get.find<HomeGetxController>();
      final candidates = [...home.popular, ...home.featured];

      final seen = <String>{'${item.id}'};
      final fallback = <ApiItem>[];

      for (final candidate in candidates) {
        if (candidate.id == null ||
            !seen.add('${candidate.id}')) {
          continue;
        }

        fallback.add(candidate);

        if (fallback.length == 4) break;
      }

      if (mounted) {
        setState(() => relatedServices = fallback);
      }
    }

    if (mounted) {
      setState(() => loading = false);
    }
  }

  String _text(dynamic value) {
    if (value == null) return '';

    if (value is String || value is num) {
      final result = value.toString().trim();
      return result.toLowerCase() == 'null' ? '' : result;
    }

    if (value is Map) {
      for (final key in const [
        'label',
        'formatted',
        'value',
        'name',
        'title',
        'text',
        'description',
      ]) {
        final result = _text(value[key]);

        if (result.isNotEmpty) return result;
      }

      return '';
    }

    if (value is List) {
      return value
          .map(_text)
          .where((part) => part.isNotEmpty)
          .join('، ');
    }

    return '';
  }

  String get _duration {
    final raw = item.raw;

    for (final key in const [
      'duration_label',
      'formatted_duration',
    ]) {
      final explicit = _text(raw[key]);

      if (explicit.isNotEmpty) return explicit;
    }

    final duration =
        raw['duration'] ?? raw['duration_minutes'] ?? raw['minutes'];

    if (duration is Map) {
      final label = _text(
        duration['label'] ??
            duration['formatted'] ??
            duration['duration_label'],
      );

      if (label.isNotEmpty) return label;

      final minutes =
          duration['minutes'] ?? duration['value'] ?? duration['duration'];

      return _formatMinutes(minutes);
    }

    if (raw['duration_hours'] != null) {
      final hours = _text(raw['duration_hours']);

      if (hours.isNotEmpty) return '$hours ساعة';
    }

    final rawDurationText = _text(duration);

    if (rawDurationText.isNotEmpty &&
        num.tryParse(rawDurationText) == null) {
      return rawDurationText;
    }

    return _formatMinutes(duration);
  }

  String _formatMinutes(dynamic value) {
    final minutes = value is num ? value : num.tryParse('$value');

    if (minutes == null || minutes <= 0) return '';

    if (minutes >= 60 && minutes % 60 == 0) {
      final hours = (minutes / 60).toInt();

      return '$hours ${hours == 1 ? 'ساعة' : 'ساعات'}';
    }

    return '${minutes == minutes.roundToDouble() ? minutes.toInt() : minutes} دقيقة';
  }

  double? _ratingValue() {
    final raw = item.raw;

    dynamic value = raw['rating'] ??
        raw['average_rating'] ??
        raw['rating_average'] ??
        raw['reviews_avg'] ??
        raw['average'];

    if (value is Map) {
      value =
          value['average'] ?? value['avg'] ?? value['value'] ?? value['score'];
    }

    value ??= reviewMeta['average'] ?? reviewMeta['avg'];

    if (value == null) return null;

    return double.tryParse('$value');
  }

  String _ratingCount() {
    final raw = item.raw;

    final count = raw['reviews_count'] ??
        raw['review_count'] ??
        raw['ratings_count'] ??
        reviewMeta['total'] ??
        reviewMeta['count'];

    if (count == null ||
        '$count'.trim().isEmpty ||
        '$count' == 'null') {
      return '';
    }

    return '$count';
  }

  String get _price => item.price.trim();

  String get _description {
    final details = item.description.trim();

    if (details.isNotEmpty) return details;

    return _text(
      item.raw['details'] ?? item.raw['long_description'],
    );
  }

  List<_ServiceFact> get _facts {
    final raw = item.raw;
    final facts = <_ServiceFact>[];

    if (_duration.isNotEmpty) {
      facts.add(
        _ServiceFact(
          Icons.schedule_rounded,
          'المدة',
          _duration,
        ),
      );
    }

    final suitableFor = _text(
      raw['suitable_for'] ??
          raw['suitable_for_label'] ??
          raw['ideal_for'] ??
          raw['audience'] ??
          raw['target_audience'],
    );

    if (suitableFor.isNotEmpty) {
      facts.add(
        _ServiceFact(
          Icons.verified_user_outlined,
          'مناسبة لـ',
          suitableFor,
        ),
      );
    }

    final includes = _text(
      raw['includes'] ??
          raw['what_included'] ??
          raw['service_includes'] ??
          raw['benefits'] ??
          raw['features'],
    );

    if (includes.isNotEmpty) {
      facts.add(
        _ServiceFact(
          Icons.check_circle_outline_rounded,
          'يشمل',
          includes,
        ),
      );
    }

    return facts;
  }

  void _openBooking() {
    if (item.id == null) {
      Get.snackbar(
        'تعذّر الحجز',
        'معرّف الخدمة غير متوفر من الخادم.',
      );
      return;
    }

    Get.to(
          () => BookingScreen(service: item),
      transition: Transition.rightToLeft,
    );
  }

  void _openService(ApiItem service) {
    final serviceId = service.id;

    if (serviceId == null) {
      Get.snackbar(
        'تعذّر فتح الخدمة',
        'معرّف الخدمة غير موجود في البيانات القادمة من الخادم.',
        snackPosition: SnackPosition.BOTTOM,
      );

      debugPrint(
        '[ServiceDetails] Related service has no ID: ${service.raw}',
      );

      return;
    }

    if (serviceId == item.id) return;

    Get.to(
          () => ServiceDetailsScreen(item: service),
      transition: Transition.rightToLeft,
      preventDuplicates: false,
    );
  }

  void _openStaff(ApiItem staff) {
    Get.to(
          () => StaffDetailsScreen(staff: staff),
      transition: Transition.rightToLeft,
    );
  }

  @override
  Widget build(BuildContext context) {
    final rating = _ratingValue();
    final count = _ratingCount();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: CustomScrollView(
          slivers: [
            // الصورة والكارد داخل Stack واحد.
            // هذا يجعل الكارد فوق الصورة فعلًا، وليس خلفها.
            SliverToBoxAdapter(
              child: SizedBox(
                height: 292,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: _HeroImage(item: item),
                    ),
                    Positioned(
                      top: 160,
                      left: 14,
                      right: 14,
                      child: _ServiceIntroCard(
                        item: item,
                        duration: _duration,
                        rating: rating,
                        ratingCount: count,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // يبدأ محتوى الصفحة بعد انتهاء مساحة الكارد،
            // حتى لا يغطي الكارد قسم "عن الخدمة".
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  if (loading) ...[
                    const SizedBox(height: 0),
                    const LinearProgressIndicator(
                      minHeight: 2,
                      color: AppColors.action,
                      backgroundColor: Colors.transparent,
                    ),
                  ],

                  if (error.isNotEmpty) ...[
                    const SizedBox(height: 0),
                    ErrorState(
                      message: error,
                      onRetry: load,
                    ),
                  ],

                  if (_description.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    const _SectionHeading(title: 'عن الخدمة'),
                    const SizedBox(height: 6),
                    Text(
                      _description,
                      textAlign: TextAlign.start,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 13,
                        height: 1.9,
                      ),
                    ),
                  ],

                  if (_facts.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    ..._facts.map(
                          (fact) => _FactRow(fact: fact),
                    ),
                  ],

                  if (serviceStaff.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const _SectionHeading(title: 'من الفريق'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.start,
                      children: serviceStaff.map((staff) {
                        return _StaffChip(
                          staff: staff,
                          onTap: () => _openStaff(staff),
                        );
                      }).toList(),
                    ),
                  ],

                  const SizedBox(height: 16),
                  _SectionHeading(
                    title: 'تقييمات وآراء المراجعين',
                    trailing: rating == null
                        ? null
                        : '${rating.toStringAsFixed(1)} ★',
                  ),
                  const SizedBox(height: 8),

                  if (reviews.isEmpty && !loading)
                    const Text(
                      'لا توجد تقييمات لهذه الخدمة حتى الآن.',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    )
                  else
                    ...reviews.take(3).map(
                          (review) => _ReviewTile(review: review),
                    ),

                  Align(
                    alignment: Alignment.topRight,
                    child: TextButton.icon(
                      onPressed: item.id == null
                          ? null
                          : () => Get.to(
                            () => ServiceReviewsScreen(
                          serviceId: item.id!,
                          serviceName: item.name,
                          initialReviews: reviews,
                        ),
                        transition: Transition.rightToLeft,
                      ),

                      label: const Text(
                        'عرض جميع تقييمات الخدمة',
                      ),

                    ),
                  ),

                  Align(
                    alignment: Alignment.topRight,
                    child: TextButton.icon(
                      onPressed: () => Get.to(
                            () => const PlaceReviewsScreen(),
                        transition: Transition.rightToLeft,
                      ),

                      label: const Text(
                        'عرض تقييمات المنشأة',
                      ),
                    ),
                  ),

                  if (relatedServices.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const _SectionHeading(title: 'قد يعجبك أيضًا'),
                    const SizedBox(height: 10),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        const gap = 10.0;
                        final width =
                            (constraints.maxWidth - gap) / 2;

                        return Wrap(
                          spacing: gap,
                          runSpacing: gap,
                          children: relatedServices.take(4).map((service) {
                            return SizedBox(
                              width: width,
                              child: _RelatedServiceCard(
                                item: service,
                                onTap: () => _openService(service),
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ],

                  const SizedBox(height: 12),
                ]),
              ),
            ),
          ],
        ),
        bottomNavigationBar: _BookingBottomBar(
          price: _price,
          onBook: _openBooking,
          enabled: item.id != null,
        ),
      ),
    );
  }
}

class _HeroImage extends StatelessWidget {
  const _HeroImage({required this.item});

  final ApiItem item;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 202,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (item.image.trim().isNotEmpty)
            Image.network(
              item.image,
              webHtmlElementStrategy:
              WebHtmlElementStrategy.prefer,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) =>
              const _ServicePhotoFallback(),
            )
          else
            const _ServicePhotoFallback(),

          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: .28),
                    Colors.transparent,
                    Colors.black.withValues(alpha: .12),
                  ],
                  stops: const [0, .45, 1],
                ),
              ),
            ),
          ),

          Positioned(
            top: MediaQuery.paddingOf(context).top + 8,
            right: 14,
            child: _CircleAction(
              icon: Icons.arrow_back_ios_new,
              onTap: () => Navigator.of(context).maybePop(),
            ),
          ),

          Positioned(
            top: MediaQuery.paddingOf(context).top + 8,
            left: 14,
            child: const _BrandMark(),
          ),
        ],
      ),
    );
  }
}

class _ServicePhotoFallback extends StatelessWidget {
  const _ServicePhotoFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.peach,
      alignment: Alignment.center,
      child: const Icon(
        Icons.medical_services_outlined,
        color: AppColors.action,
        size: 72,
      ),
    );
  }
}

class _CircleAction extends StatelessWidget {
  const _CircleAction({
    required this.icon,
    required this.onTap,
  });

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: .94),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(
            icon,
            color: AppColors.ink,
            size: 22,
          ),
        ),
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 39,
      height: 39,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .94),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Image.asset(
        'assets/images/logo.png',
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => const Icon(
          Icons.health_and_safety_rounded,
          color: AppColors.action,
        ),
      ),
    );
  }
}

class _ServiceIntroCard extends StatelessWidget {
  const _ServiceIntroCard({
    required this.item,
    required this.duration,
    required this.rating,
    required this.ratingCount,
  });

  final ApiItem item;
  final String duration;
  final double? rating;
  final String ratingCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.line.withValues(alpha: .8),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: .08),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            item.name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 20,
              height: 1.25,
              fontWeight: FontWeight.w900,
            ),
          ),

          if (item.subtitle.trim().isNotEmpty &&
              item.subtitle.trim() != duration)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                item.subtitle,
                textAlign: TextAlign.end,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                ),
              ),
            ),

          const SizedBox(height: 8),

          Wrap(
            alignment: WrapAlignment.center,
            spacing: 7,
            runSpacing: 7,
            children: [
              if (rating != null && rating! > 0)
                _InfoBadge(
                  icon: Icons.star_rounded,
                  text:
                  '${rating!.toStringAsFixed(1)}${ratingCount.isNotEmpty ? ' ($ratingCount)' : ''}',
                  color: AppColors.gold,
                ),

              if (duration.isNotEmpty)
                _InfoBadge(
                  icon: Icons.schedule_rounded,
                  text: duration,
                  color: AppColors.action,
                ),

              if (item.price.trim().isNotEmpty)
                _InfoBadge(
                  icon: Icons.payments_outlined,
                  text: item.price,
                  color: AppColors.action,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoBadge extends StatelessWidget {
  const _InfoBadge({
    required this.icon,
    required this.text,
    required this.color,
  });

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _ServiceFact {
  const _ServiceFact(this.icon, this.title, this.value);

  final IconData icon;
  final String title;
  final String value;
}

class _FactRow extends StatelessWidget {
  const _FactRow({required this.fact});

  final _ServiceFact fact;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            fact.icon,
            color: AppColors.action,
            size: 17,
          ),
          const SizedBox(width: 8),
          Text(
            '${fact.title}: ',
            style: const TextStyle(
              color: AppColors.ink,
              fontWeight: FontWeight.w900,
              fontSize: 12,
            ),
          ),
          Expanded(
            child: Text(
              fact.value,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    this.trailing,
  });

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 23,
          decoration: BoxDecoration(
            color: AppColors.action,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        if (trailing != null)
          Text(
            trailing!,
            style: const TextStyle(
              color: AppColors.gold,
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
      ],
    );
  }
}

class _StaffChip extends StatelessWidget {
  const _StaffChip({
    required this.staff,
    required this.onTap,
  });

  final ApiItem staff;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Container(
          constraints: const BoxConstraints(
            minWidth: 120,
            maxWidth: 168,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: 9,
            vertical: 7,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipOval(
                child: SizedBox(
                  width: 34,
                  height: 34,
                  child: staff.image.isNotEmpty
                      ? Image.network(
                    staff.image,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                    const _StaffFallback(),
                  )
                      : const _StaffFallback(),
                ),
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      staff.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if (staff.subtitle.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        staff.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StaffFallback extends StatelessWidget {
  const _StaffFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.peach,
      alignment: Alignment.center,
      child: const Icon(
        Icons.person_rounded,
        color: AppColors.action,
      ),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.review});

  final Map<String, dynamic> review;

  String _reviewText(List<String> keys) {
    for (final key in keys) {
      final value = review[key];

      if (value != null &&
          '$value'.trim().isNotEmpty &&
          '$value' != 'null') {
        return '$value'.trim();
      }
    }

    return '';
  }

  @override
  Widget build(BuildContext context) {
    final name = _reviewText([
      'customer_name',
      'name',
      'user_name',
      'author',
    ]);

    final comment = _reviewText([
      'comment',
      'review',
      'body',
      'content',
      'message',
    ]);

    final reply = _reviewText([
      'reply',
      'owner_reply',
      'response',
    ]);

    final rating = _reviewText([
      'rating',
      'stars',
      'score',
    ]);

    final date = _reviewText([
      'created_at_label',
      'date_label',
      'created_at',
      'date',
    ]);

    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 37,
                height: 37,
                decoration: BoxDecoration(
                  color: AppColors.peach,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.person_outline_rounded,
                  color: AppColors.action,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isEmpty ? 'مراجع' : name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if (date.isNotEmpty)
                      Text(
                        date,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 10,
                        ),
                      ),
                  ],
                ),
              ),
              if (rating.isNotEmpty)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      color: AppColors.gold,
                      size: 16,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      rating,
                      style: const TextStyle(
                        color: AppColors.gold,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
            ],
          ),

          if (comment.isNotEmpty) ...[
            const SizedBox(height: 9),
            Text(
              comment,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 12,
                height: 1.7,
              ),
            ),
          ],

          if (reply.isNotEmpty) ...[
            const SizedBox(height: 9),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.peach,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'رد المنشأة: $reply',
                style: const TextStyle(
                  color: AppColors.mintDark,
                  fontSize: 11,
                  height: 1.6,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RelatedServiceCard extends StatelessWidget {
  const _RelatedServiceCard({
    required this.item,
    required this.onTap,
  });

  final ApiItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final duration = _readDuration(item.raw);
    final rating = _readRating(item.raw);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 96,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (item.image.isNotEmpty)
                      Image.network(
                        item.image,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                        const _ServicePhotoFallback(),
                      )
                    else
                      const _ServicePhotoFallback(),

                    if (rating != null)
                      Positioned(
                        top: 7,
                        right: 7,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                rating.toStringAsFixed(1),
                                style: const TextStyle(
                                  color: AppColors.ink,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(width: 2),
                              const Icon(
                                Icons.star_rounded,
                                color: AppColors.gold,
                                size: 12,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        height: 1.4,
                      ),
                    ),

                    if (duration.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          const Icon(
                            Icons.schedule_rounded,
                            color: AppColors.muted,
                            size: 12,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              duration,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 8),

                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.price.isEmpty
                                ? 'السعر حسب الخدمة'
                                : item.price,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.action,
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.arrow_forward_ios,
                          size: 17,
                          color: AppColors.action,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _readDuration(Map<String, dynamic> raw) {
    for (final key in const [
      'duration_label',
      'formatted_duration',
    ]) {
      final value = raw[key];

      if (value != null && '$value'.trim().isNotEmpty) {
        return '$value';
      }
    }

    final value =
        raw['duration_minutes'] ?? raw['duration'] ?? raw['minutes'];

    if (value is num && value > 0) {
      if (value >= 60 && value % 60 == 0) {
        return '${(value / 60).toInt()} ساعات';
      }

      return '${value.toInt()} دقيقة';
    }

    return '';
  }

  double? _readRating(Map<String, dynamic> raw) {
    dynamic value =
        raw['rating'] ?? raw['average_rating'] ?? raw['average'];

    if (value is Map) {
      value = value['average'] ?? value['value'] ?? value['score'];
    }

    return value == null ? null : double.tryParse('$value');
  }
}

class _BookingBottomBar extends StatelessWidget {
  const _BookingBottomBar({
    required this.price,
    required this.onBook,
    required this.enabled,
  });

  final String price;
  final VoidCallback onBook;
  final bool enabled;

  String get _priceValue {
    final value = price
        .replaceAll('₪', '')
        .replaceAll('شيكل', '')
        .trim();

    return value.isEmpty ? '—' : value;
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: Colors.white,
            border: const Border(
              top: BorderSide(color: AppColors.line),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.ink.withValues(alpha: .06),
                blurRadius: 18,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Row(
            textDirection: TextDirection.rtl,
            children: [
              SizedBox(
                width: 100,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'السعر',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      textDirection: TextDirection.ltr,
                      children: [
                        Text(
                          _priceValue,
                          style: const TextStyle(
                            color: AppColors.action,
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(width: 5),
                        const Text(
                          '₪',
                          style: TextStyle(
                            color: AppColors.action,
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 49,
                  child: FilledButton.icon(
                    onPressed: enabled ? onBook : null,
                    icon: const Icon(
                      Icons.calendar_month_rounded,
                      size: 18,
                    ),
                    label: const Text('احجزي الآن'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.action,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: AppColors.line,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      textStyle: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                      ),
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
}