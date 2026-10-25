
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../getx_controller/home_getx_controller.dart';
import '../../models/api_item.dart';
import '../../widget/medical_card.dart';
import '../live/live_screen.dart';
import '../notifications/notifications_screen.dart';
import 'catalog_screen.dart';
import 'service_details_screen.dart';
import 'staff_details_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const Color _background = Color(0xFFF7FFFC);
  static const Color _ink = Color(0xFF243B3A);
  static const Color _green = Color(0xFF238778);
  static const Color _mint = Color(0xFFB7FBED);
  static const Color _pink = Color(0xFFFACBEF);
  static const Color _muted = Color(0xFF718583);
  static const Color _line = Color(0xFFDCEFEA);

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<HomeGetxController>();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _background,
        body: SafeArea(
          child: RefreshIndicator(
            color: _green,
            backgroundColor: Colors.white,
            onRefresh: controller.fetchHome,
            child: Obx(() {
              final hasContent =
                  controller.categories.isNotEmpty ||
                      controller.popular.isNotEmpty ||
                      controller.featured.isNotEmpty ||
                      controller.staff.isNotEmpty;

              if (controller.isLoading.value && !hasContent) {
                return const _PageState(
                  icon: Icons.hourglass_top_rounded,
                  title: 'نجهّز لكِ تجربة دوري',
                  message: 'جاري تحميل البيانات من الخادم...',
                  loading: true,
                );
              }

              if (controller.error.isNotEmpty && !hasContent) {
                return _PageState(
                  icon: Icons.cloud_off_rounded,
                  title: 'تعذّر تحميل البيانات',
                  message: controller.error.value,
                  actionLabel: 'إعادة المحاولة',
                  onAction: controller.fetchHome,
                );
              }

              final placeName = _firstText([
                controller.place['name'],
                controller.place['display_name'],
              ]);

              final tagline = _firstText([
                controller.place['tagline'],
                controller.place['description'],
              ]);

              return CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        _Header(
                          name: placeName.isEmpty
                              ? 'دوري للرعاية الطبية'
                              : placeName,
                          tagline: tagline.isEmpty
                              ? 'رعايتك الصحية أقرب وأسهل'
                              : tagline,
                          onNotifications: () => Get.to(
                                () => const NotificationsScreen(),
                            transition: Transition.rightToLeft,
                          ),
                        ),

                        const SizedBox(height: 18),

                        _HomeHero(
                          place: controller.place,
                          banners: controller.banners,
                          onBookingTap: () => _openCatalog(),
                        ),

                        if (controller.queue.value != null) ...[
                          const SizedBox(height: 18),
                          _QueueSummary(
                            queue: controller.queue.value!,
                            onTap: () => Get.to(
                                  () => const LiveScreen(active: true),
                              transition: Transition.rightToLeft,
                            ),
                          ),
                        ],

                        const SizedBox(height: 29),

                        _SectionTitle(
                          title: 'التصنيفات',
                          subtitle: 'اختاري التخصص أو الخدمة المناسبة لكِ',
                          action: 'كل الخدمات',
                          onAction: _openCatalog,
                        ),

                        const SizedBox(height: 15),

                        if (controller.categories.isEmpty)
                          const _EmptyPanel(
                            icon: Icons.medical_services_outlined,
                            title: 'الخدمات الطبية',
                            message:
                            'ستظهر التصنيفات هنا عند توفرها من الخادم.',
                          )
                        else
                          SizedBox(
                            height: 112,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: controller.categories.length
                                  .clamp(0, 12)
                                  .toInt(),
                              separatorBuilder: (_, __) =>
                              const SizedBox(width: 10),
                              itemBuilder: (context, index) {
                                final category =
                                controller.categories[index];

                                const categoryColors = [
                                  _mint,
                                  _pink,
                                  Color(0xFFEAF4FF),
                                  Color(0xFFEAF7F1),
                                ];

                                return _CategoryTile(
                                  name: category.name,
                                  image: category.image,
                                  color: categoryColors[
                                  index % categoryColors.length],
                                  onTap: () => Get.to(
                                        () => CatalogScreen(
                                      doctors: false,
                                      categoryId: category.id == null
                                          ? null
                                          : '${category.id}',
                                      categoryName: category.name,
                                    ),
                                    transition: Transition.rightToLeft,
                                  ),
                                );
                              },
                            ),
                          ),

                        if (controller.featured.isNotEmpty) ...[
                          const SizedBox(height: 29),
                          _SectionTitle(
                            title: 'عروض وخدمات مميزة',
                            subtitle: 'خدمات مختارة لكِ من العيادة',
                            action: 'عرض الكل',
                            onAction: _openCatalog,
                          ),
                          const SizedBox(height: 14),
                          _ServiceGrid(
                            items: controller.featured.take(4).toList(),
                            onTap: _openService,
                          ),
                        ],

                        if (controller.popular.isNotEmpty) ...[
                          const SizedBox(height: 29),
                          _SectionTitle(
                            title: 'الأكثر طلبًا',
                            subtitle: 'خدمات متاحة للحجز',
                            action: 'عرض الكل',
                            onAction: _openCatalog,
                          ),
                          const SizedBox(height: 14),
                          _ServiceGrid(
                            items: controller.popular.take(4).toList(),
                            onTap: _openService,
                          ),
                        ],

                        if (controller.featured.isEmpty &&
                            controller.popular.isEmpty)
                          _EmptyPanel(
                            icon: Icons.medical_services_outlined,
                            title: 'الخدمات',
                            message: controller.error.isNotEmpty
                                ? controller.error.value
                                : 'لا توجد خدمات متاحة للعرض حاليًا.',
                            actionLabel: 'تصفح الخدمات',
                            onAction: _openCatalog,
                          ),

                        const SizedBox(height: 22),

                        const _VisitTipBanner(),

                        const SizedBox(height: 29),

                        _SectionTitle(
                          title: 'الأطباء والفريق الطبي',
                          subtitle: 'تعرّفي على مقدمي الرعاية',
                          action: 'عرض الفريق',
                          onAction: () => _openCatalog(doctors: true),
                        ),

                        const SizedBox(height: 14),

                        if (controller.staff.isEmpty)
                          const _EmptyPanel(
                            icon: Icons.groups_2_outlined,
                            title: 'الفريق الطبي',
                            message:
                            'ستظهر بيانات الفريق عند توفرها من الخادم.',
                          )
                        else
                          SizedBox(
                            height: 176,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: controller.staff.length
                                  .clamp(0, 8)
                                  .toInt(),
                              separatorBuilder: (_, __) =>
                              const SizedBox(width: 11),
                              itemBuilder: (context, index) {
                                final staff = controller.staff[index];

                                return _DoctorCard(
                                  item: staff,
                                  onTap: () => Get.to(
                                        () => StaffDetailsScreen(staff: staff),
                                    transition: Transition.rightToLeft,
                                  ),
                                );
                              },
                            ),
                          ),

                        if (controller.reviews.isNotEmpty) ...[
                          const SizedBox(height: 29),
                          const _SectionTitle(
                            title: 'آراء المراجعين',
                            subtitle: 'تقييمات متاحة من النظام',
                          ),
                          const SizedBox(height: 14),
                          ...controller.reviews.take(3).map(
                                (review) => _ReviewCard(
                              name: review.name,
                              description: review.description,
                            ),
                          ),
                        ],

                        const SizedBox(height: 22),
                        const _Footer(),
                      ]),
                    ),
                  ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }

  static String _firstText(List<dynamic> values) {
    for (final value in values) {
      if (value == null) continue;

      final text = value.toString().trim();

      if (text.isNotEmpty && text.toLowerCase() != 'null') {
        return text;
      }
    }

    return '';
  }

  static void _openCatalog({bool doctors = false}) {
    Get.to(
          () => CatalogScreen(doctors: doctors),
      transition: Transition.rightToLeft,
    );
  }

  static void _openService(ApiItem item) {
    Get.to(
          () => ServiceDetailsScreen(item: item),
      transition: Transition.rightToLeft,
    );
  }
}

// -----------------------------------------------------------------------------
// رأس الصفحة
// -----------------------------------------------------------------------------

class _Header extends StatelessWidget {
  const _Header({
    required this.name,
    required this.tagline,
    required this.onNotifications,
  });

  final String name;
  final String tagline;
  final VoidCallback onNotifications;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [
                Color(0xFF238778),
                Color(0xFF243B3A),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF238778).withValues(alpha: .17),
                blurRadius: 13,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: const Icon(
            Icons.health_and_safety_rounded,
            color: Colors.white,
            size: 27,
          ),
        ),

        const SizedBox(width: 11),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF243B3A),
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                tagline,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF718583),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(width: 8),

        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          child: InkWell(
            onTap: onNotifications,
            borderRadius: BorderRadius.circular(15),
            child: Container(
              width: 45,
              height: 45,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: const Color(0xFFDCEFEA)),
              ),
              child: const Icon(
                Icons.notifications_none_rounded,
                color: Color(0xFF238778),
                size: 23,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// البانر الرئيسي
// -----------------------------------------------------------------------------

class _HomeHero extends StatelessWidget {
  const _HomeHero({
    required this.place,
    required this.banners,
    required this.onBookingTap,
  });

  final Map<String, dynamic> place;
  final List<dynamic> banners;
  final VoidCallback onBookingTap;

  String _readText(List<dynamic> values, String fallback) {
    for (final value in values) {
      if (value == null) continue;

      final text = value.toString().trim();

      if (text.isNotEmpty && text.toLowerCase() != 'null') {
        return text;
      }
    }

    return fallback;
  }

  @override
  Widget build(BuildContext context) {
    Map<String, dynamic> banner = {};

    if (banners.isNotEmpty && banners.first.raw is Map) {
      banner = Map<String, dynamic>.from(banners.first.raw as Map);
    }

    final title = _readText(
      [banner['title'], place['headline']],
      'رعايتك الصحية تبدأ بموعد مناسب',
    );

    final subtitle = _readText(
      [
        banner['subtitle'],
        banner['description'],
        place['tagline'],
      ],
      'تصفحي الخدمات الطبية والأطباء واحجزي موعدك بسهولة من تطبيق دوري.',
    );

    const bannerAsset = 'assets/images/dori_medical_banner.png';

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 255),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFF243B3A),
        borderRadius: BorderRadius.circular(27),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF238778).withValues(alpha: .17),
            blurRadius: 22,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              bannerAsset,
              fit: BoxFit.cover,
              alignment: Alignment.center,
              errorBuilder: (_, __, ___) => const _HeroArtwork(),
            ),
          ),

          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerRight,
                  end: Alignment.centerLeft,
                  colors: [
                    const Color(0xFF243B3A).withValues(alpha: .96),
                    const Color(0xFF243B3A).withValues(alpha: .84),
                    const Color(0xFF243B3A).withValues(alpha: .45),
                    const Color(0xFF243B3A).withValues(alpha: .18),
                  ],
                  stops: const [0, .43, .75, 1],
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .17),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: .13),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        size: 15,
                        color: Color(0xFFB7FBED),
                      ),
                      SizedBox(width: 6),
                      Text(
                        'رعاية طبية منظمة',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    height: 1.35,
                    fontWeight: FontWeight.w900,
                  ),
                ),

                const SizedBox(height: 9),

                Text(
                  subtitle,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFF1F8F6),
                    fontSize: 12,
                    height: 1.75,
                  ),
                ),

                const SizedBox(height: 17),

                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    child: InkWell(
                      onTap: onBookingTap,
                      borderRadius: BorderRadius.circular(15),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 12,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.calendar_month_rounded,
                              size: 19,
                              color: Color(0xFF238778),
                            ),
                            SizedBox(width: 8),
                            Text(
                              'احجزي موعدًا',
                              style: TextStyle(
                                color: Color(0xFF243B3A),
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                              ),
                            ),
                            SizedBox(width: 5),
                            Icon(
                              Icons.arrow_back_rounded,
                              size: 17,
                              color: Color(0xFF238778),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroArtwork extends StatelessWidget {
  const _HeroArtwork();

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [
                Color(0xFF238778),
                Color(0xFF245D57),
                Color(0xFF243B3A),
              ],
            ),
          ),
        ),

        Positioned(
          left: -30,
          bottom: -55,
          child: Container(
            width: 190,
            height: 190,
            decoration: BoxDecoration(
              color: const Color(0xFFB7FBED).withValues(alpha: .13),
              shape: BoxShape.circle,
            ),
          ),
        ),

        Positioned(
          left: 28,
          top: 28,
          child: Icon(
            Icons.health_and_safety_rounded,
            size: 112,
            color: Colors.white.withValues(alpha: .09),
          ),
        ),

        Positioned(
          left: 95,
          bottom: 35,
          child: Icon(
            Icons.medical_services_rounded,
            size: 42,
            color: const Color(0xFFFACBEF).withValues(alpha: .42),
          ),
        ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// عنوان القسم
// -----------------------------------------------------------------------------

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    required this.subtitle,
    this.action,
    this.onAction,
  });

  final String title;
  final String subtitle;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 4,
          height: 35,
          decoration: BoxDecoration(
            color: const Color(0xFF238778),
            borderRadius: BorderRadius.circular(8),
          ),
        ),

        const SizedBox(width: 9),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFF243B3A),
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF718583),
                  fontSize: 11,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),

        if (action != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF238778),
              padding: const EdgeInsetsDirectional.fromSTEB(7, 8, 0, 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  action!,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(Icons.chevron_left_rounded, size: 18),
              ],
            ),
          ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// تصنيفات الخدمات
// -----------------------------------------------------------------------------

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.name,
    required this.image,
    required this.color,
    required this.onTap,
  });

  final String name;
  final String image;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 94,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(19),
          child: Column(
            children: [
              Container(
                width: 72,
                height: 72,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .65),
                  borderRadius: BorderRadius.circular(23),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: .9),
                    width: 2,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: image.trim().isNotEmpty
                      ? Image.network(
                    image,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.medical_services_outlined,
                      color: Color(0xFF238778),
                      size: 30,
                    ),
                  )
                      : const Icon(
                    Icons.medical_services_outlined,
                    color: Color(0xFF238778),
                    size: 30,
                  ),
                ),
              ),
              const SizedBox(height: 7),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF243B3A),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// كروت الخدمات الأفقية
// -----------------------------------------------------------------------------

class _ServiceGrid extends StatelessWidget {
  const _ServiceGrid({
    required this.items,
    required this.onTap,
  });

  final List<ApiItem> items;
  final ValueChanged<ApiItem> onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: items.map((item) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: MedicalCard(
            item: item,
            onTap: () => onTap(item),
          ),
        );
      }).toList(),
    );
  }
}

class _VisitTipBanner extends StatelessWidget {
  const _VisitTipBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
          colors: [Color(0xFFE5F8F3), Color(0xFFF5E8F0)],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.insights_rounded,
            color: Color(0xFF238778),
            size: 31,
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'رتّبي زيارتك بسهولة',
                  style: TextStyle(
                    color: Color(0xFF243B3A),
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'احجزي موعدك مسبقًا لتوفير وقت الانتظار',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Color(0xFF718583),
                    fontSize: 11,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Color(0xFF718583),
            size: 15,
          ),
        ],
      ),
    );
  }
}

class _ServiceImageFallback extends StatelessWidget {
  const _ServiceImageFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFFACBEF).withValues(alpha: .35),
      alignment: Alignment.center,
      child: const Icon(
        Icons.medical_services_outlined,
        color: Color(0xFF238778),
        size: 38,
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// بطاقات الفريق الطبي
// -----------------------------------------------------------------------------

class _DoctorCard extends StatelessWidget {
  const _DoctorCard({
    required this.item,
    required this.onTap,
  });

  final ApiItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final specialty = item.subtitle.trim();

    return SizedBox(
      width: 145,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(21),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(21),
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 13, 10, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(21),
              border: Border.all(color: const Color(0xFFDCEFEA)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 69,
                  height: 69,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFFFACBEF),
                      width: 2,
                    ),
                  ),
                  child: ClipOval(
                    child: item.image.trim().isNotEmpty
                        ? Image.network(
                      item.image,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                      const _DoctorFallback(),
                    )
                        : const _DoctorFallback(),
                  ),
                ),

                const SizedBox(height: 10),

                Text(
                  item.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF243B3A),
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    height: 1.3,
                  ),
                ),

                if (specialty.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    specialty,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF718583),
                      fontSize: 10,
                    ),
                  ),
                ],

                const Spacer(),

                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'الملف المهني',
                      style: TextStyle(
                        color: Color(0xFF238778),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(width: 2),
                    Icon(
                      Icons.chevron_left_rounded,
                      color: Color(0xFF238778),
                      size: 15,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DoctorFallback extends StatelessWidget {
  const _DoctorFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFFACBEF).withValues(alpha: .4),
      alignment: Alignment.center,
      child: const Icon(
        Icons.person_rounded,
        color: Color(0xFF238778),
        size: 35,
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// ملخص الدور الحي
// -----------------------------------------------------------------------------

class _QueueSummary extends StatelessWidget {
  const _QueueSummary({
    required this.queue,
    required this.onTap,
  });

  final Map<String, dynamic> queue;
  final VoidCallback onTap;

  String _readNumber(dynamic value) {
    if (value == null) return '—';

    if (value is Map) {
      value = value['label'] ??
          value['number'] ??
          value['ticket_number'] ??
          value['current_number'];
    }

    if (value == null) return '—';

    final text = value.toString().trim();

    if (text.isEmpty || text.toLowerCase() == 'null') {
      return '—';
    }

    return text;
  }

  @override
  Widget build(BuildContext context) {
    final now = _readNumber(
      queue['now_serving'] ?? queue['current_ticket'],
    );

    final waiting = _readNumber(
      queue['waiting_count'] ??
          queue['waiting'] ??
          queue['people_waiting'],
    );

    final minutes = _readNumber(
      queue['estimated_wait_minutes'] ??
          queue['estimated_wait'] ??
          queue['wait_minutes'],
    );

    final isOpen = queue['is_open'] ?? queue['queue_open'];

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [
                Color(0xFFDFFFF6),
                Color(0xFFF4FFFB),
              ],
            ),
            border: Border.all(color: const Color(0xFFDCEFEA)),
          ),
          child: Column(
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.confirmation_number_outlined,
                    color: Color(0xFF238778),
                    size: 23,
                  ),
                  SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'متابعة الدور الحي',
                      style: TextStyle(
                        color: Color(0xFF243B3A),
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_left_rounded,
                    color: Color(0xFF238778),
                  ),
                ],
              ),

              const SizedBox(height: 15),

              Row(
                children: [
                  _QueueMetric(value: now, label: 'يُخدم الآن'),
                  _QueueMetric(value: waiting, label: 'بانتظار الدور'),
                  _QueueMetric(
                    value: minutes == '—' ? '—' : '$minutes د',
                    label: 'انتظار متوقع',
                  ),
                ],
              ),

              if (isOpen is bool) ...[
                const SizedBox(height: 11),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isOpen
                            ? Icons.check_circle_outline_rounded
                            : Icons.info_outline_rounded,
                        size: 16,
                        color: isOpen
                            ? const Color(0xFF238778)
                            : const Color(0xFF718583),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        isOpen
                            ? 'الدور مفتوح للاستقبال'
                            : 'الاستقبال غير متاح حاليًا',
                        style: TextStyle(
                          color: isOpen
                              ? const Color(0xFF238778)
                              : const Color(0xFF718583),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _QueueMetric extends StatelessWidget {
  const _QueueMetric({
    required this.value,
    required this.label,
  });

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsetsDirectional.only(end: 6),
        padding: const EdgeInsets.symmetric(
          horizontal: 3,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .78),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Column(
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF243B3A),
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF718583),
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// حالات الفراغ والخطأ
// -----------------------------------------------------------------------------

class _EmptyPanel extends StatelessWidget {
  const _EmptyPanel({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFDCEFEA)),
      ),
      child: Row(
        children: [
          Container(
            width: 47,
            height: 47,
            decoration: BoxDecoration(
              color: const Color(0xFFFACBEF).withValues(alpha: .38),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(
              icon,
              color: const Color(0xFF238778),
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF243B3A),
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: const TextStyle(
                    color: Color(0xFF718583),
                    fontSize: 11,
                    height: 1.6,
                  ),
                ),
                if (actionLabel != null && onAction != null) ...[
                  const SizedBox(height: 5),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      onPressed: onAction,
                      child: Text(actionLabel!),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PageState extends StatelessWidget {
  const _PageState({
    required this.icon,
    required this.title,
    required this.message,
    this.loading = false,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final bool loading;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(
          height: MediaQuery.sizeOf(context).height * .65,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(26),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (loading)
                    const CircularProgressIndicator(
                      color: Color(0xFF238778),
                    )
                  else
                    Icon(
                      icon,
                      size: 48,
                      color: const Color(0xFF238778),
                    ),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF243B3A),
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF718583),
                      height: 1.6,
                    ),
                  ),
                  if (actionLabel != null && onAction != null) ...[
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: onAction,
                      icon: const Icon(Icons.refresh_rounded),
                      label: Text(actionLabel!),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// التقييمات والتذييل
// -----------------------------------------------------------------------------

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({
    required this.name,
    required this.description,
  });

  final String name;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: const Color(0xFFDCEFEA)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 39,
            height: 39,
            decoration: BoxDecoration(
              color: const Color(0xFFFACBEF).withValues(alpha: .4),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.format_quote_rounded,
              color: Color(0xFF238778),
              size: 23,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF243B3A),
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (description.trim().isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    description,
                    style: const TextStyle(
                      color: Color(0xFF718583),
                      fontSize: 11,
                      height: 1.65,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 9,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: const Color(0xFFDCEFEA)),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.favorite_rounded,
              size: 14,
              color: Color(0xFF238778),
            ),
            SizedBox(width: 7),
            Text(
              'دوري • رعايتك الصحية أولويتنا',
              style: TextStyle(
                color: Color(0xFF718583),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
