
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../api/api_client.dart';
import '../../api/api_settings.dart';

import '../../getx_controller/home_getx_controller.dart';
import '../../models/api_item.dart';
import '../../widget/medical_card.dart';
import '../live/live_screen.dart';
import '../booking/bookings_screen.dart';
import '../booking/booking_details_screen.dart';
import '../notifications/notifications_screen.dart';
import 'catalog_screen.dart';
import 'service_details_screen.dart';
import 'staff_details_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const Color _background = Color(0xFFF7FFFC);
  static const Color _green = Color(0xFF238778);
  static const Color _mint = Color(0xFFB7FBED);
  static const Color _pink = Color(0xFFFACBEF);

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
                      controller.staff.isNotEmpty ||
                      controller.reviews.isNotEmpty ||
                      controller.banners.isNotEmpty;

              if (controller.isLoading.value && !hasContent) {
                return const _PageState(
                  icon: Icons.hourglass_top_rounded,
                  title: 'نجهّز لكِ تجربة My Doctor',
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
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 22),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        _Header(
                          name: placeName.isEmpty
                              ? 'My Doctor للرعاية الطبية'
                              : placeName,
                          tagline: tagline.isEmpty
                              ? 'رعايتك الصحية أقرب وأسهل'
                              : tagline,
                          onNotifications: () => Get.to(
                                () => const NotificationsScreen(),
                            transition: Transition.rightToLeft,
                          ),
                          onLogoTap: () => Get.to(
                                () => PlaceDetailsScreen(
                              initialPlace: Map<String, dynamic>.from(
                                controller.place,
                              ),
                            ),
                            transition: Transition.rightToLeft,
                          ),
                        ),

                        const SizedBox(height: 18),

                        _HomeHero(
                          place: controller.place,
                          banners: controller.banners,
                        ),

                        const SizedBox(height: 10),
                        _ClinicStatusCard(
                          place: controller.place,
                          reviews: controller.reviews.toList(),
                        ),

                        const SizedBox(height: 18),
                        _QueueSummary(
                          fallbackQueue: controller.queue.value ?? const <String, dynamic>{},
                          onTap: () => Get.to(
                                () => const LiveScreen(active: true),
                            transition: Transition.rightToLeft,
                          ),
                        ),

                        const SizedBox(height: 29),

                        _SectionTitle(
                          title: 'التصنيفات',
                          subtitle: 'تصفحي الأقسام الطبية',
                          action: 'كل التصنيفات',
                          onAction: _openCategories,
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
                                final categoryId = _categoryIdentifier(category);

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
                                      categoryId: categoryId,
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
                            subtitle: 'خدمات مختارة لكِ',
                            action: 'عرض الكل',
                            onAction: () => _openServiceSection(
                              title: 'عروض وخدمات مميزة',
                              items: controller.featured.toList(),
                            ),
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
                            onAction: () => _openServiceSection(
                              title: 'الأكثر طلبًا',
                              items: controller.popular.toList(),
                            ),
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

                        const SizedBox(height: 25),
                        const _BestVisitTimeCard(),

                        const SizedBox(height: 29),

                        _SectionTitle(
                          title: 'الفريق الطبي',
                          subtitle: 'تعرّفي على أطبائنا ومختصينا',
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
                            subtitle: 'تجارب وآراء من زاروا العيادة',
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            height: 175,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: controller.reviews.length.clamp(0, 6).toInt(),
                              separatorBuilder: (_, __) => const SizedBox(width: 11),
                              itemBuilder: (context, index) {
                                final review = controller.reviews[index];
                                return SizedBox(
                                  width: 270,
                                  child: _ReviewCard(
                                    name: review.name,
                                    description: review.description,
                                    rating: review.raw['rating'] ?? review.raw['stars'] ?? review.raw['score'],
                                  ),
                                );
                              },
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

  static String? _categoryIdentifier(ApiItem category) {
    final raw = category.raw;
    final nested = raw['category'];

    final value = category.id ??
        raw['category_id'] ??
        raw['categoryId'] ??
        raw['uuid'] ??
        raw['slug'] ??
        (nested is Map ? nested['id'] ?? nested['category_id'] ?? nested['slug'] : null);

    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty || text.toLowerCase() == 'null' ? null : text;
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
          () => CatalogScreen(
        doctors: doctors,
        screenTitle: doctors ? 'الأطباء والفريق الطبي' : 'كل الخدمات',
      ),
      transition: Transition.rightToLeft,
    );
  }

  static void _openCategories() {
    Get.to(
          () => const _AllCategoriesScreen(),
      transition: Transition.rightToLeft,
    );
  }

  // Each Home section opens its own list with the same section's items.
  // This prevents the Featured list and Popular list from overwriting each other.
  static void _openServiceSection({
    required String title,
    required List<ApiItem> items,
  }) {
    Get.to(
          () => CatalogScreen(
        doctors: false,
        screenTitle: title,
        initialItems: items,
      ),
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
// شاشة جميع التصنيفات
// هذه الشاشة تعرض التصنيفات نفسها، ولا تحول المستخدم إلى قائمة الخدمات العامة.
// -----------------------------------------------------------------------------

class _AllCategoriesScreen extends StatefulWidget {
  const _AllCategoriesScreen();

  @override
  State<_AllCategoriesScreen> createState() => _AllCategoriesScreenState();
}

class _AllCategoriesScreenState extends State<_AllCategoriesScreen> {
  late final HomeGetxController _homeController;
  List<ApiItem> _categories = <ApiItem>[];
  bool _loading = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _homeController = Get.find<HomeGetxController>();
    // Show the home cache immediately, then ask the dedicated categories API
    // for the full list. This avoids a blank screen while the request runs.
    _categories = _homeController.categories.toList();
    _loading = _categories.isEmpty;
    _loadCategories();
  }

  Future<void> _loadCategories({bool showLoading = false}) async {
    if (showLoading && mounted && !_loading) {
      setState(() {
        _loading = true;
        _error = '';
      });
    } else if (showLoading) {
      _error = '';
    }

    try {
      final response = await ApiClient.instance.get(
        ApiSettings.categories,
        authenticated: false,
      );

      dynamic value = response['data'];
      for (var depth = 0; depth < 5; depth++) {
        if (value is List) break;
        if (value is! Map) break;
        dynamic next;
        for (final key in [
          'categories',
          'items',
          'results',
          'data',
        ]) {
          if (value[key] != null) {
            next = value[key];
            break;
          }
        }
        if (next == null) break;
        value = next;
      }

      if (value is List) {
        final loaded = value
            .whereType<Map>()
            .map((item) => ApiItem.fromJson(Map<String, dynamic>.from(item)))
            .where((item) => item.name.trim().isNotEmpty)
            .toList();

        if (mounted && loaded.isNotEmpty) {
          setState(() {
            _categories = loaded;
            _error = '';
          });
        } else if (mounted && loaded.isEmpty && _categories.isEmpty) {
          setState(() {
            _error = 'لا توجد تصنيفات متاحة حاليًا.';
          });
        }
      }
    } catch (error) {
      debugPrint('Could not load all categories: $error');
      if (mounted && _categories.isEmpty) {
        setState(() {
          _error = 'تعذّر تحميل التصنيفات. تحققي من الاتصال ثم حاولي مرة أخرى.';
        });
      }
    } finally {
      if (mounted && _loading) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF7FFFC),
        appBar: AppBar(
          backgroundColor: const Color(0xFFF7FFFC),
          foregroundColor: const Color(0xFF243B3A),
          elevation: 0,
          centerTitle: true,
          title: const Text(
            'كل التصنيفات',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
          ),
          leading: IconButton(
            tooltip: 'رجوع',
            onPressed: Get.back,
            icon: const Icon(Icons.arrow_back_ios_new),
          ),
          actions: [
            IconButton(
              tooltip: 'تحديث التصنيفات',
              onPressed: () => _loadCategories(showLoading: _categories.isEmpty),
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        body: _categories.isEmpty
            ? Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_loading)
                  const CircularProgressIndicator(
                    color: Color(0xFF238778),
                  )
                else
                  Container(
                    width: 66,
                    height: 66,
                    decoration: BoxDecoration(
                      color: const Color(0xFFB7FBED).withValues(alpha: .55),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: const Icon(
                      Icons.category_outlined,
                      size: 30,
                      color: Color(0xFF238778),
                    ),
                  ),
                const SizedBox(height: 14),
                Text(
                  _loading
                      ? 'جاري تحميل التصنيفات...'
                      : 'تعذّر عرض التصنيفات',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF243B3A),
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
                if (_error.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    _error,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF718583),
                      fontSize: 12,
                      height: 1.6,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                if (!_loading)
                  FilledButton.icon(
                    onPressed: () => _loadCategories(showLoading: true),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('إعادة المحاولة'),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF238778),
                      foregroundColor: Colors.white,
                    ),
                  ),
              ],
            ),
          ),
        )
            : RefreshIndicator(
          color: const Color(0xFF238778),
          onRefresh: () => _loadCategories(),
          child: GridView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: _categories.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: .94,
            ),
            itemBuilder: (context, index) {
              final category = _categories[index];
              final id = HomeScreen._categoryIdentifier(category);
              final rawCount = category.raw['services_count'] ??
                  category.raw['servicesCount'] ??
                  category.raw['service_count'] ??
                  category.raw['items_count'];
              final count = rawCount == null ? null : '$rawCount';

              return _AllCategoryCard(
                name: category.name,
                image: category.image,
                count: count,
                index: index,
                onTap: () => Get.to(
                      () => CatalogScreen(
                    doctors: false,
                    categoryId: id,
                    categoryName: category.name,
                    screenTitle: category.name,
                  ),
                  transition: Transition.rightToLeft,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _AllCategoryCard extends StatelessWidget {
  const _AllCategoryCard({
    required this.name,
    required this.image,
    required this.count,
    required this.index,
    required this.onTap,
  });

  final String name;
  final String image;
  final String? count;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const backgrounds = [
      Color(0xFFDEF8F1),
      Color(0xFFFCE8F6),
      Color(0xFFE8F2FF),
      Color(0xFFFFF0E4),
    ];
    final background = backgrounds[index % backgrounds.length];

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFDCEFEA)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF243B3A).withValues(alpha: .035),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Expanded(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: background,
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(13),
                    child: image.trim().isEmpty
                        ? const Icon(
                      Icons.category_rounded,
                      size: 38,
                      color: Color(0xFF238778),
                    )
                        : Image.network(
                      image,
                      fit: BoxFit.cover,
                      webHtmlElementStrategy:
                      WebHtmlElementStrategy.prefer,
                      errorBuilder: (_, __, ___) => const Center(
                        child: Icon(
                          Icons.category_rounded,
                          size: 38,
                          color: Color(0xFF238778),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF243B3A),
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  height: 1.3,
                ),
              ),
              if (count != null && count!.trim().isNotEmpty && count != 'null') ...[
                const SizedBox(height: 4),
                Text(
                  '$count خدمة',
                  style: const TextStyle(
                    color: Color(0xFF718583),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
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

// -----------------------------------------------------------------------------
// رأس الصفحة
// -----------------------------------------------------------------------------

class _Header extends StatelessWidget {
  const _Header({
    required this.name,
    required this.tagline,
    required this.onNotifications,
    required this.onLogoTap,
  });

  final String name;
  final String tagline;
  final VoidCallback onNotifications;
  final VoidCallback onLogoTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          child: InkWell(
            onTap: onLogoTap,
            borderRadius: BorderRadius.circular(15),
            child: Container(
              width: 46,
              height: 46,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: const Color(0xFFDCEFEA)),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF243B3A).withValues(alpha: .07),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  'assets/images/logo.png',
                  width: 40,
                  height: 40,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.health_and_safety_rounded,
                    color: Color(0xFF238778),
                    size: 26,
                  ),
                ),
              ),
            ),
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
// تفاصيل المنشأة القادمة من API
// -----------------------------------------------------------------------------

class PlaceDetailsScreen extends StatefulWidget {
  const PlaceDetailsScreen({
    super.key,
    required this.initialPlace,
  });

  final Map<String, dynamic> initialPlace;

  @override
  State<PlaceDetailsScreen> createState() => _PlaceDetailsScreenState();
}
class _PlaceDetailsScreenState extends State<PlaceDetailsScreen> {
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadDetails();
  }

  Future<Map<String, dynamic>> _loadDetails() async {
    try {
      final response = await ApiClient.instance.get(
        ApiSettings.placeInfo,
        authenticated: false,
      );
      dynamic value = response['data'];
      for (var i = 0; i < 4; i++) {
        if (value is Map && value['data'] is Map &&
            value.keys.every((key) => ['data', 'meta', 'message', 'success'].contains('$key'))) {
          value = value['data'];
        } else {
          break;
        }
      }
      if (value is Map) {
        return <String, dynamic>{
          ...widget.initialPlace,
          ...Map<String, dynamic>.from(value),
        };
      }
    } catch (e) {
      debugPrint('Could not refresh place details: $e');
    }
    return Map<String, dynamic>.from(widget.initialPlace);
  }


  String _detailText(dynamic value) {
    if (value == null) return '';
    if (value is String || value is num || value is bool) {
      final text = value.toString().trim();
      return text.toLowerCase() == 'null' ? '' : text;
    }
    if (value is List) {
      return value.map(_detailText).where((v) => v.isNotEmpty).join('، ');
    }
    if (value is Map) {
      final parts = <String>[];
      for (final entry in value.entries) {
        final nested = _detailText(entry.value);
        if (nested.isNotEmpty) parts.add('${entry.key}: $nested');
      }
      return parts.join('\n');
    }
    return '';
  }

  dynamic _findDetail(Map<String, dynamic> source, String key) {
    if (source.containsKey(key)) return source[key];
    for (final parent in ['data', 'place', 'details', 'profile', 'attributes']) {
      final value = source[parent];
      if (value is Map) {
        final result = _findDetail(Map<String, dynamic>.from(value), key);
        if (result != null) return result;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF7FFFC),
        appBar: AppBar(
          backgroundColor: const Color(0xFFF7FFFC),
          foregroundColor: const Color(0xFF243B3A),
          elevation: 0,
          title: const Text(
            'تفاصيل المنشأة',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
          ),
          leading: IconButton(
            tooltip: 'رجوع',
            onPressed: Get.back,
            icon: const Icon(Icons.arrow_back_ios_new),
          ),
          actions: [
            IconButton(
              tooltip: 'تحديث التفاصيل',
              onPressed: () => setState(() => _future = _loadDetails()),
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        body: FutureBuilder<Map<String, dynamic>>(
          future: _future,
          builder: (context, snapshot) {
            final source = snapshot.data ?? widget.initialPlace;
            final title = _detailText(source['name'] ?? source['display_name'] ?? source['title']);
            final description = _detailText(
              source['description'] ?? source['about'] ?? source['tagline'] ?? source['summary'],
            );
            final logo = _absoluteImageUrl(_findBannerImage([
              source['logo_url'], source['logo'], source['image_url'],
              source['image'], source['avatar_url'],
            ]));
            final open = _asNullableBool(
              source['open_now'] ?? source['is_open'] ?? source['isOpen'],
            );
            final openingHours = _findDetail(source, 'opening_hours') ??
                _findDetail(source, 'hours') ??
                _findDetail(source, 'business_hours') ??
                _findDetail(source, 'working_hours') ??
                _findDetail(source, 'schedule');
            final address = _detailText(
              source['address'] ?? source['location'] ?? source['address_line'],
            );
            final phone = _detailText(source['phone'] ?? source['phone_number'] ?? source['contact_phone']);
            final email = _detailText(source['email'] ?? source['contact_email']);
            final website = _detailText(source['website'] ?? source['website_url'] ?? source['url']);

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFE5F8F2), Colors.white],
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: const Color(0xFFDCEFEA)),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 86,
                        height: 86,
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(23),
                          border: Border.all(color: const Color(0xFFDCEFEA)),
                        ),
                        child: logo.isNotEmpty
                            ? ClipRRect(
                          borderRadius: BorderRadius.circular(17),
                          child: Image.network(
                            logo,
                            fit: BoxFit.contain,
                            webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.health_and_safety_rounded,
                              size: 43,
                              color: Color(0xFF238778),
                            ),
                          ),
                        )
                            : const Icon(
                          Icons.health_and_safety_rounded,
                          size: 43,
                          color: Color(0xFF238778),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        title.isEmpty ? 'My Doctor' : title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFF243B3A),
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      if (description.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          description,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFF718583),
                            fontSize: 12,
                            height: 1.8,
                          ),
                        ),
                      ],
                      if (open != null) ...[
                        const SizedBox(height: 14),
                        _PlaceStatusPill(isOpen: open),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const _SectionTitle(
                  title: 'معلومات المنشأة',
                  subtitle: 'التفاصيل التي يوفرها الخادم',
                ),
                const SizedBox(height: 12),
                if (address.isNotEmpty)
                  _PlaceInfoRow(icon: Icons.location_on_outlined, title: 'العنوان', value: address),
                if (phone.isNotEmpty)
                  _PlaceInfoRow(icon: Icons.phone_outlined, title: 'الهاتف', value: phone),
                if (email.isNotEmpty)
                  _PlaceInfoRow(icon: Icons.email_outlined, title: 'البريد الإلكتروني', value: email),
                if (website.isNotEmpty)
                  _PlaceInfoRow(icon: Icons.language_rounded, title: 'الموقع الإلكتروني', value: website),
                if (_hasOpeningHours(openingHours))
                  _OpeningHoursCard(value: openingHours),
                if (address.isEmpty && phone.isEmpty && email.isEmpty &&
                    website.isEmpty && !_hasOpeningHours(openingHours) && description.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFDCEFEA)),
                    ),
                    child: Text(
                      snapshot.hasError
                          ? 'تعذّر تحميل التفاصيل الآن. اضغطي تحديث للمحاولة مجددًا.'
                          : 'لم يرسل الخادم تفاصيل إضافية لهذه المنشأة.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xFF718583), height: 1.6),
                    ),
                  ),
                if (snapshot.connectionState == ConnectionState.waiting)
                  const Padding(
                    padding: EdgeInsets.all(18),
                    child: Center(
                      child: CircularProgressIndicator(color: Color(0xFF238778)),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PlaceStatusPill extends StatelessWidget {
  const _PlaceStatusPill({required this.isOpen});
  final bool isOpen;

  @override
  Widget build(BuildContext context) {
    final color = isOpen ? const Color(0xFF21865D) : const Color(0xFFB76E70);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isOpen ? Icons.check_circle_rounded : Icons.schedule_rounded,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 6),
          Text(
            isOpen ? 'العيادة مفتوحة الآن' : 'العيادة مغلقة الآن',
            style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _PlaceInfoRow extends StatelessWidget {
  const _PlaceInfoRow({
    required this.icon,
    required this.title,
    required this.value,
  });
  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFDCEFEA)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFE6F8F2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: const Color(0xFF238778), size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(
                  color: Color(0xFF718583), fontSize: 11,
                )),
                const SizedBox(height: 4),
                Text(value, style: const TextStyle(
                  color: Color(0xFF243B3A), fontSize: 13,
                  fontWeight: FontWeight.w700, height: 1.55,
                )),
              ],
            ),
          ),
        ],
      ),
    );
  }
}


bool _hasOpeningHours(dynamic value) {
  if (value == null) return false;
  if (value is String) return value.trim().isNotEmpty && value.toLowerCase() != 'null';
  if (value is List) return value.isNotEmpty;
  if (value is Map) return value.isNotEmpty;
  return false;
}

class _OpeningHoursCard extends StatelessWidget {
  const _OpeningHoursCard({required this.value});

  final dynamic value;

  static const Color _ink = Color(0xFF243B3A);
  static const Color _green = Color(0xFF238778);
  static const Color _muted = Color(0xFF718583);
  static const Color _line = Color(0xFFDCEFEA);

  List<Map<String, dynamic>> _rows(dynamic source, [String? dayKey, int depth = 0]) {
    if (depth > 6 || source == null) return [];

    if (source is String) {
      final trimmed = source.trim();
      if (trimmed.isEmpty || trimmed.toLowerCase() == 'null') return [];

      // Some admin panels serialize opening_hours as a JSON string instead
      // of returning an object. Decode it so the UI can render Arabic day
      // labels and time ranges instead of printing "day: sat, open: true".
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map || decoded is List) {
          return _rows(decoded, dayKey, depth + 1);
        }
      } catch (_) {
        // Continue with the legacy plain-text parser below.
      }

      if (RegExp(r'\bday\s*:', caseSensitive: false).hasMatch(trimmed)) {
        final chunks = trimmed.split(
          RegExp(r'(?=\bday\s*:)', caseSensitive: false),
        );
        final rows = <Map<String, dynamic>>[];

        for (final chunk in chunks) {
          String field(String name) {
            final match = RegExp(
              '$name\\s*:\\s*([^,\\n]+)',
              caseSensitive: false,
            ).firstMatch(chunk);
            return match?.group(1)?.trim() ?? '';
          }

          final day = field('day');
          if (day.isEmpty) continue;

          final label = field('label');
          final open = field('open');
          final ranges = field('ranges');
          rows.add({
            'day': day,
            if (label.isNotEmpty) 'label': label,
            if (open.isNotEmpty) 'open': open.toLowerCase() == 'true',
            if (ranges.isNotEmpty) 'ranges': ranges,
          });
        }

        if (rows.isNotEmpty) return rows;
      }

      // Plain, non-structured text is handled by build()'s fallback row.
      return [];
    }

    if (source is List) {
      final result = <Map<String, dynamic>>[];
      for (final entry in source) {
        if (entry is Map) {
          final row = Map<String, dynamic>.from(entry);
          if (dayKey != null && !_hasAny(row, ['day', 'day_key', 'weekday', 'key'])) {
            row['day'] = dayKey;
          }
          result.addAll(_rows(row, null, depth + 1));
        } else if (entry is String && entry.trim().isNotEmpty) {
          result.add({
            if (dayKey != null) 'day': dayKey,
            'ranges': [entry.trim()],
          });
        }
      }
      return result;
    }

    if (source is Map) {
      final map = Map<String, dynamic>.from(source);

      // Unwrap common resource wrappers without flattening actual day objects.
      for (final wrapper in ['data', 'opening_hours', 'business_hours', 'schedule', 'days', 'hours']) {
        final nested = map[wrapper];
        if (nested != null &&
            !_hasAny(map, ['day', 'day_key', 'weekday', 'label', 'ranges', 'open', 'is_open'])) {
          return _rows(nested, dayKey, depth + 1);
        }
      }

      if (_hasAny(map, ['day', 'day_key', 'weekday', 'label', 'ranges', 'open', 'is_open', 'opens_at'])) {
        return [map];
      }

      final result = <Map<String, dynamic>>[];
      for (final entry in map.entries) {
        if (entry.value is Map) {
          final row = Map<String, dynamic>.from(entry.value as Map);
          if (!_hasAny(row, ['day', 'day_key', 'weekday', 'key'])) {
            row['day'] = entry.key;
          }
          result.addAll(_rows(row, null, depth + 1));
        } else if (entry.value is List) {
          result.addAll(_rows(entry.value, entry.key, depth + 1));
        } else if (entry.value is String && entry.value.trim().isNotEmpty) {
          result.add({'day': entry.key, 'ranges': [entry.value.trim()]});
        }
      }
      return result;
    }

    return [];
  }

  bool _hasAny(Map<String, dynamic> map, List<String> keys) =>
      keys.any((key) => map.containsKey(key) && map[key] != null);

  String _text(dynamic value) {
    if (value == null) return '';
    if (value is String || value is num || value is bool) {
      final text = value.toString().trim();
      return text.toLowerCase() == 'null' ? '' : text;
    }
    return '';
  }

  String _dayLabel(Map<String, dynamic> row) {
    final raw = _text(row['label'] ?? row['day_label'] ?? row['day'] ??
        row['weekday'] ?? row['day_key'] ?? row['key']);
    if (raw.isEmpty) return 'اليوم';

    const days = <String, String>{
      'sat': 'السبت', 'saturday': 'السبت',
      'sun': 'الأحد', 'sunday': 'الأحد',
      'mon': 'الاثنين', 'monday': 'الاثنين',
      'tue': 'الثلاثاء', 'tues': 'الثلاثاء', 'tuesday': 'الثلاثاء',
      'wed': 'الأربعاء', 'wednesday': 'الأربعاء',
      'thu': 'الخميس', 'thur': 'الخميس', 'thursday': 'الخميس',
      'fri': 'الجمعة', 'friday': 'الجمعة',
    };
    return days[raw.trim().toLowerCase()] ?? raw;
  }

  String _rangeText(dynamic raw) {
    if (raw == null) return '';
    if (raw is String || raw is num) return _text(raw);

    if (raw is List) {
      return raw.map(_rangeText).where((e) => e.isNotEmpty).join('، ');
    }

    if (raw is Map) {
      final start = _text(raw['start'] ?? raw['from'] ?? raw['opens_at'] ??
          raw['open_time'] ?? raw['start_time'] ?? raw['begin']);
      final end = _text(raw['end'] ?? raw['to'] ?? raw['closes_at'] ??
          raw['close_time'] ?? raw['end_time'] ?? raw['finish']);
      if (start.isNotEmpty && end.isNotEmpty) return '$start - $end';

      for (final key in ['label', 'formatted', 'time', 'range', 'value', 'display']) {
        final text = _rangeText(raw[key]);
        if (text.isNotEmpty) return text;
      }
      for (final entry in raw.entries) {
        if (entry.value is Map || entry.value is List || entry.value is String) {
          final text = _rangeText(entry.value);
          if (text.isNotEmpty) return text;
        }
      }
    }

    return '';
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows(value);
    final plainText = value is String ? (value as String).trim() : '';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _ink.withValues(alpha: .025),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.schedule_rounded, color: _green, size: 21),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'ساعات العمل',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (rows.isNotEmpty)
            ...rows.map((row) {
              final day = _dayLabel(row);
              final isOpen = _asNullableBool(
                row['open'] ?? row['is_open'] ?? row['isOpen'] ?? row['enabled'],
              );
              final rangesRaw = row['ranges'] ?? row['range'] ??
                  row['working_hours'] ?? row['times'] ?? row['periods'] ??
                  row['hours'];
              final ranges = _rangeText(rangesRaw);
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7FFFC),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: _line.withValues(alpha: .8)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            day,
                            style: const TextStyle(
                              color: _ink,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                          if (ranges.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              ranges,
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(
                                color: _muted,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                      decoration: BoxDecoration(
                        color: isOpen == true
                            ? const Color(0xFFE2F6EC)
                            : isOpen == false
                            ? const Color(0xFFFFEEEE)
                            : const Color(0xFFEEF4F3),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        isOpen == true ? 'مفتوح' : isOpen == false ? 'مغلق' : '—',
                        style: TextStyle(
                          color: isOpen == true
                              ? const Color(0xFF21865D)
                              : isOpen == false
                              ? const Color(0xFFB76E70)
                              : _muted,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            })
          else
            Text(
              plainText.isNotEmpty ? plainText : 'لم يرسل الخادم ساعات عمل مفصلة.',
              textAlign: TextAlign.right,
              style: const TextStyle(color: _muted, fontSize: 12, height: 1.7),
            ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// البانر الرئيسي
// -----------------------------------------------------------------------------

class _HomeHero extends StatefulWidget {
  const _HomeHero({
    required this.place,
    required this.banners,
  });

  final Map<String, dynamic> place;
  final List<dynamic> banners;

  @override
  State<_HomeHero> createState() => _HomeHeroState();
}

class _HomeHeroState extends State<_HomeHero> {
  final PageController _pageController = PageController();
  Timer? _timer;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _configureAutoPlay();
  }

  @override
  void didUpdateWidget(covariant _HomeHero oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.banners.length != widget.banners.length) {
      _currentPage = 0;
      if (_pageController.hasClients) _pageController.jumpToPage(0);
      _configureAutoPlay();
    }
  }

  void _configureAutoPlay() {
    _timer?.cancel();

    // Keep the timer ready even if the API fills the banner list after build.
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted ||
          !_pageController.hasClients ||
          widget.banners.length < 2) {
        return;
      }
      final next = (_currentPage + 1) % widget.banners.length;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  Map<String, dynamic> _rawBanner(dynamic item) {
    if (item is ApiItem) return item.raw;
    if (item is Map) return Map<String, dynamic>.from(item);
    return <String, dynamic>{};
  }

  String _readText(Map<String, dynamic> banner, List<String> keys,
      String fallback) {
    for (final key in keys) {
      final value = banner[key];
      if (value == null || value is Map || value is List) continue;
      final text = value.toString().trim();
      if (text.isNotEmpty && text.toLowerCase() != 'null') return text;
    }
    return fallback;
  }

  String _bannerImage(Map<String, dynamic> banner) {
    final candidates = <dynamic>[
      banner['image_url'],
      banner['mobile_image_url'],
      banner['desktop_image_url'],
      banner['cover_image_url'],
      banner['image'],
      banner['banner_image'],
      banner['image_path'],
      banner['mobile_image'],
      banner['desktop_image'],
      banner['media_url'],
      banner['media'],
      banner['thumbnail_url'],
      banner['file_url'],
      banner['background_image'],
    ];
    return _absoluteImageUrl(_findBannerImage(candidates));
  }

  String _readLinkValue(dynamic value, [int depth = 0]) {
    if (depth > 7 || value == null) return '';

    if (value is String || value is num) {
      final text = value.toString().trim();
      if (text.isEmpty || text.toLowerCase() == 'null') return '';
      return text;
    }

    if (value is List) {
      for (final entry in value) {
        final found = _readLinkValue(entry, depth + 1);
        if (found.isNotEmpty) return found;
      }
      return '';
    }

    if (value is! Map) return '';

    final map = Map<String, dynamic>.from(value);
    final actionType = (map['type'] ??
        map['action_type'] ??
        map['link_type'] ??
        map['target_type'] ??
        map['action'] ??
        '')
        .toString()
        .trim()
        .toLowerCase();

    // Prefer specific resource IDs over a generic `value` such as
    // "service_details" or "open_screen".
    final resourceId = map['service_id'] ??
        map['category_id'] ??
        map['staff_id'] ??
        map['doctor_id'] ??
        map['booking_id'] ??
        map['target_id'] ??
        map['resource_id'] ??
        map['id'];
    final screenHint = (map['target_screen'] ?? map['screen_name'] ??
        map['screen'] ?? map['page_name'] ?? map['page'] ??
        map['route_name'] ?? map['destination'] ??
        map['action_value'] ?? map['value'] ?? '')
        .toString().trim().toLowerCase();

    if (resourceId != null && resourceId.toString().trim().isNotEmpty) {
      if (screenHint.contains('service')) return '/services/$resourceId';
      if (screenHint.contains('categor')) return '/categories/$resourceId';
      if (screenHint.contains('staff') || screenHint.contains('doctor') ||
          screenHint.contains('team')) return '/staff/$resourceId';
      if (screenHint.contains('booking') || screenHint.contains('appointment')) {
        return '/bookings/$resourceId';
      }
    }

    if (actionType.contains('service') && resourceId != null) {
      return '/services/$resourceId';
    }
    if (actionType.contains('category') && resourceId != null) {
      return '/categories/$resourceId';
    }
    if ((actionType.contains('staff') ||
        actionType.contains('doctor') ||
        actionType.contains('team')) &&
        resourceId != null) {
      return '/staff/$resourceId';
    }
    if (actionType.contains('queue') || actionType.contains('live')) {
      return '/queue';
    }
    if (actionType.contains('busy') ||
        actionType.contains('insight') ||
        actionType.contains('best_time')) {
      return '/insights/busy-hours';
    }
    if (actionType.contains('booking') || actionType.contains('appointment')) {
      return resourceId == null ? '/bookings' : '/bookings/$resourceId';
    }
    if (actionType.contains('place') ||
        actionType.contains('clinic') ||
        actionType.contains('about') ||
        actionType.contains('details')) {
      return '/places';
    }

    // Explicit URL/path properties are safest, because they preserve the
    // exact destination configured in the backend.
    for (final key in [
      'link_url',
      'target_url',
      'action_url',
      'click_url',
      'redirect_url',
      'external_url',
      'deep_link',
      'deeplink',
      'href',
      'uri',
      'route',
      'route_name',
      'path',
      'screen',
      'screen_name',
      'target_screen',
      'page',
      'page_name',
      'url',
      'link',
      'destination_url',
      'destination',
      'to',
      'button_url',
      'button_link',
      'cta_url',
      'cta_link',
      'click_through_url',
      'landing_url',
      'mobile_link',
      'web_link',
      'internal_url',
      'internal_link',
      'external_link',
      'navigation_url',
      'screen_path',
      'route_path',
      'link_path',
      'target_route',
      'action_link',
      'open_url',
      'redirect',
      'link_to',
      'navigate_to',
      'target_path',
      'screen_route',
      'destination_route',
    ]) {
      final candidate = map[key];
      if (candidate == null || candidate is Map || candidate is List) continue;
      final text = candidate.toString().trim();
      if (text.isEmpty || text.toLowerCase() == 'null') continue;

      // A nested object with an image URL is media, not a click action.
      if ((key == 'url' || key == 'link') &&
          (text.toLowerCase().endsWith('.png') ||
              text.toLowerCase().endsWith('.jpg') ||
              text.toLowerCase().endsWith('.jpeg') ||
              text.toLowerCase().endsWith('.webp') ||
              text.toLowerCase().endsWith('.gif'))) {
        continue;
      }
      return text;
    }

    // Support schemas that separate action type and action value.
    final actionValue = map['action_value'] ??
        map['button_value'] ??
        map['link_value'] ??
        map['target_value'] ??
        map['destination_value'] ??
        map['value'];

    if (actionValue != null && actionValue is! Map && actionValue is! List) {
      final text = actionValue.toString().trim();
      if (text.isNotEmpty) {
        if (text.contains('://') || text.startsWith('/') || text.contains('/')) {
          return text;
        }
        if (actionType.contains('service') && text != 'service') {
          return '/services/$text';
        }
        if (actionType.contains('category') && text != 'category') {
          return '/categories/$text';
        }
        if (actionType.contains('staff') || actionType.contains('doctor')) {
          if (text != 'staff' && text != 'doctor') return '/staff/$text';
        }
        if (actionType.contains('screen') ||
            actionType.contains('page') ||
            actionType.contains('internal')) {
          return text;
        }
      }
    }

    for (final key in [
      'data',
      'attributes',
      'action_data',
      'action',
      'cta',
      'button',
      'click_action',
      'link_data',
      'target_data',
      'payload',
      'params',
      'options',
      'arguments',
      'properties',
      'settings',
      'metadata',
      'target',
      'destination',
      'navigation',
      'link_target',
      'screen_target',
    ]) {
      final nested = _readLinkValue(map[key], depth + 1);
      if (nested.isNotEmpty) return nested;
    }

    return '';
  }

  String _bannerLink(Map<String, dynamic> banner) {
    String clean(dynamic value) => value == null ? '' : value.toString().trim();

    final type = clean(
      banner['action_type'] ??
          banner['button_type'] ??
          banner['link_type'] ??
          banner['target_type'] ??
          banner['destination_type'] ??
          banner['navigation_type'] ??
          banner['click_action_type'] ??
          banner['type'] ??
          banner['action'],
    ).toLowerCase();

    final screen = clean(
      banner['target_screen'] ??
          banner['action_screen'] ??
          banner['screen_name'] ??
          banner['screen'] ??
          banner['target_page'] ??
          banner['page_name'] ??
          banner['page'] ??
          banner['route_name'] ??
          banner['navigation_target'],
    ).toLowerCase();

    final actionValue = banner['action_value'] ??
        banner['button_value'] ??
        banner['link_value'] ??
        banner['target_value'] ??
        banner['destination_value'] ??
        banner['screen_id'] ??
        banner['page_id'] ??
        banner['target_slug'] ??
        banner['link_id'] ??
        banner['value'];

    final targetId = banner['service_id'] ??
        banner['category_id'] ??
        banner['staff_id'] ??
        banner['doctor_id'] ??
        banner['booking_id'] ??
        banner['action_id'] ??
        banner['target_id'] ??
        banner['resource_id'] ??
        banner['link_id'] ??
        banner['screen_id'] ??
        banner['page_id'] ??
        banner['target_slug'];

    // Explicit links from the backend take priority. Skip a plain `url`
    // when it is the same value as the banner image itself.
    for (final key in [
      'link_url',
      'target_url',
      'action_url',
      'click_url',
      'redirect_url',
      'external_url',
      'deep_link',
      'deeplink',
      'href',
      'uri',
      'button_url',
      'button_link',
      'cta_url',
      'cta_link',
      'click_through_url',
      'landing_url',
      'mobile_link',
      'web_link',
      'internal_url',
      'internal_link',
      'external_link',
      'navigation_url',
      'screen_path',
      'route_path',
      'link_path',
      'target_route',
      'action_link',
      'open_url',
      'redirect',
      'link_to',
      'navigate_to',
      'target_path',
      'screen_route',
      'destination_route',
      'url',
    ]) {
      final raw = banner[key];
      final found = _readLinkValue(raw);
      if (found.isEmpty) continue;

      final imageValue = _readImageValue(
        banner['image_url'] ??
            banner['mobile_image_url'] ??
            banner['desktop_image_url'] ??
            banner['image'] ??
            banner['banner_image'] ??
            banner['image_path'] ??
            banner['mobile_image'] ??
            banner['desktop_image'] ??
            banner['media_url'] ??
            banner['thumbnail_url'] ??
            banner['file_url'] ??
            banner['background_image'],
      );
      if (key == 'url' && imageValue.isNotEmpty && found == imageValue) {
        continue;
      }

      final lower = found.toLowerCase();
      final looksLikeImage = RegExp(r'\.(png|jpe?g|webp|gif|svg)([?#].*)?$')
          .hasMatch(lower);
      if (looksLikeImage && (key == 'url' || key == 'link')) continue;

      if (found.contains('://') ||
          found.startsWith('/') ||
          found.contains('/') ||
          key.endsWith('_url') ||
          key == 'href' ||
          key == 'uri') {
        return found;
      }
    }

    // Translate a typed in-app action into the screen/resource it targets.
    final hints = '$type $screen ${clean(actionValue).toLowerCase()}';
    if (targetId != null && clean(targetId).isNotEmpty) {
      if (hints.contains('service')) return '/services/$targetId';
      if (hints.contains('categor')) return '/categories/$targetId';
      if (hints.contains('staff') ||
          hints.contains('doctor') ||
          hints.contains('team')) {
        return '/staff/$targetId';
      }
      if (hints.contains('booking') || hints.contains('appointment')) {
        return '/bookings/$targetId';
      }
    }

    if (hints.contains('busy') ||
        hints.contains('best_time') ||
        hints.contains('best-time') ||
        hints.contains('insight')) {
      return '/insights/busy-hours';
    }
    if (hints.contains('queue') || hints.contains('live')) return '/queue';
    if (hints.contains('notification')) return '/notifications';
    if (hints.contains('booking') || hints.contains('appointment')) {
      return '/bookings';
    }
    if (hints.contains('staff') ||
        hints.contains('doctor') ||
        hints.contains('team')) {
      return '/staff';
    }
    if (hints.contains('service') || hints.contains('catalog')) {
      return '/services';
    }
    if (hints.contains('categor')) return '/categories';
    if (hints.contains('place') ||
        hints.contains('clinic') ||
        hints.contains('about') ||
        hints.contains('detail')) {
      return '/places';
    }
    if (hints.contains('home') || hints.contains('main')) return '/home';

    // Some backends put the route string directly in `route`, `path`, `link`,
    // `screen`, or nested action/CTA fields.
    for (final key in [
      'route',
      'path',
      'screen',
      'screen_name',
      'target_screen',
      'page',
      'page_name',
      'route_name',
      'link',
      'target',
      'destination',
      'action',
      'cta',
      'button',
      'click_action',
      'link_data',
      'target_data',
      'payload',
      'metadata',
      'navigation',
      'link_target',
      'screen_target',
    ]) {
      final found = _readLinkValue(banner[key]);
      if (found.isEmpty) continue;
      final lower = found.toLowerCase();
      final domainLike = RegExp(
        r'^[A-Za-z0-9.-]+\.[A-Za-z]{2,}([/:?#].*)?$',
      ).hasMatch(found);
      if (lower.contains('://') ||
          domainLike ||
          found.startsWith('/') ||
          found.contains('/') ||
          const [
            'home',
            'main',
            'services',
            'service',
            'categories',
            'category',
            'staff',
            'doctor',
            'doctors',
            'team',
            'queue',
            'live',
            'bookings',
            'booking',
            'appointments',
            'appointment',
            'notifications',
            'busy-hours',
            'best-time',
            'place',
            'clinic',
            'details',
            'categories_screen',
            'category_screen',
            'category_details',
            'category_details_screen',
            'services_screen',
            'service_details',
            'service_details_screen',
            'catalog_screen',
            'staff_screen',
            'doctors_screen',
            'bookings_screen',
            'notifications_screen',
            'live_queue',
            'queue_screen',
            'place_details',
            'place_details_screen',
            'clinic_details',
            'clinic_details_screen',
            'best_visit_time',
          ].contains(lower)) {
        return found;
      }
    }

    return '';
  }

  String _readImageValue(dynamic value, [int depth = 0]) {
    if (depth > 5 || value == null) return '';
    if (value is String) return value.trim();
    if (value is Map) {
      for (final key in [
        'url', 'image_url', 'original_url', 'original', 'src', 'path',
        'full_url', 'download_url', 'thumbnail_url',
      ]) {
        final nested = value[key];
        if (nested is String && nested.trim().isNotEmpty) return nested.trim();
      }
      for (final key in ['data', 'attributes', 'image', 'media', 'file']) {
        final nested = _readImageValue(value[key], depth + 1);
        if (nested.isNotEmpty) return nested;
      }
    }
    if (value is List) {
      for (final item in value) {
        final found = _readImageValue(item, depth + 1);
        if (found.isNotEmpty) return found;
      }
    }
    return '';
  }

  Future<void> _openBannerLink(String link) async {
    final value = link.trim();
    if (value.isEmpty) return;

    final urlLike = RegExp(r'^[A-Za-z0-9.-]+\.[A-Za-z]{2,}([/:?#].*)?$')
        .hasMatch(value);
    final launchValue = urlLike && !value.contains('://')
        ? 'https://$value'
        : value;
    final uri = Uri.tryParse(launchValue);
    final baseHost = Uri.parse(ApiSettings.baseUrl).host.toLowerCase();
    final isHttp = uri != null &&
        (uri.scheme.toLowerCase() == 'http' ||
            uri.scheme.toLowerCase() == 'https');
    final isSameHost = isHttp &&
        uri!.host.toLowerCase() == baseHost;

    // Links to our own API/site can describe an in-app destination. Convert
    // those URLs to route paths first instead of opening a browser page.
    if (uri != null && isHttp && !isSameHost) {
      try {
        final opened = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        if (!opened && mounted) {
          Get.snackbar(
            'تعذّر فتح الرابط',
            'لم يتمكن الجهاز من فتح الرابط المرسل من الخادم.',
            snackPosition: SnackPosition.BOTTOM,
          );
        }
      } catch (e) {
        debugPrint('Could not open banner link: $e');
        if (mounted) {
          Get.snackbar(
            'تعذّر فتح الرابط',
            'تحققي من الرابط المرسل من الخادم ثم حاولي مرة أخرى.',
            snackPosition: SnackPosition.BOTTOM,
          );
        }
      }
      return;
    }

    var routeSource = isSameHost
        ? uri!.path
        : (uri != null && uri.hasScheme && !isHttp
        ? '${uri.host}${uri.path}'
        : value);
    routeSource = routeSource.replaceFirst(
      RegExp(
        '^/?api/v\\d+/places/${RegExp.escape(ApiSettings.placeSlug)}/?',
        caseSensitive: false,
      ),
      '',
    );
    routeSource = routeSource.replaceFirst(
      RegExp(
        '^/?places/${RegExp.escape(ApiSettings.placeSlug)}/?',
        caseSensitive: false,
      ),
      '',
    );

    final normalizedRoute = _normalizeBannerRoute(routeSource.trim());
    final route = normalizedRoute.toLowerCase().replaceFirst(RegExp(r'^/+'), '');
    if (route == 'categories' || route == 'category' ||
        route == 'all-categories' || route == 'all_categories') {
      Get.to(
            () => const _AllCategoriesScreen(),
        transition: Transition.rightToLeft,
      );
    } else if (route.contains('busy-hours') ||
        route.contains('best-time') ||
        route.contains('insights')) {
      Get.to(
            () => const BusyHoursScreen(),
        transition: Transition.rightToLeft,
      );
    } else if (route.contains('queue') || route.contains('live')) {
      Get.to(
            () => const LiveScreen(active: true),
        transition: Transition.rightToLeft,
      );
    } else if (route.contains('staff') ||
        route.contains('doctor') ||
        route.contains('team')) {
      final id = RegExp(r'(?:staff|doctor|team)s?/([^/?#]+)')
          .firstMatch(route)
          ?.group(1);

      ApiItem? matchedStaff;
      if (id != null && Get.isRegistered<HomeGetxController>()) {
        final controller = Get.find<HomeGetxController>();
        for (final item in controller.staff) {
          if ('${item.id}' == id) {
            matchedStaff = item;
            break;
          }
        }
      }

      Get.to(
            () => matchedStaff == null
            ? const CatalogScreen(doctors: true)
            : StaffDetailsScreen(staff: matchedStaff!),
        transition: Transition.rightToLeft,
      );
    } else if (route.contains('service') ||
        route.contains('category') ||
        route.contains('catalog')) {
      final serviceId = RegExp(
        r'(?:services?|service[-_]?details?)/([^/?#]+)',
      ).firstMatch(route)?.group(1);
      final categoryId = RegExp(
        r'(?:categories?|category[-_]?details?)/([^/?#]+)',
      ).firstMatch(route)?.group(1);

      ApiItem? matchedService;
      if (serviceId != null && Get.isRegistered<HomeGetxController>()) {
        final controller = Get.find<HomeGetxController>();
        for (final item in [...controller.featured, ...controller.popular]) {
          if ('${item.id}' == serviceId) {
            matchedService = item;
            break;
          }
        }
      }

      if (matchedService != null) {
        Get.to(
              () => ServiceDetailsScreen(item: matchedService!),
          transition: Transition.rightToLeft,
        );
      } else {
        final controller = Get.isRegistered<HomeGetxController>()
            ? Get.find<HomeGetxController>()
            : null;

        ApiItem? category;
        if (categoryId != null && controller != null) {
          for (final item in controller.categories) {
            if ('${item.id}' == categoryId) {
              category = item;
              break;
            }
          }
        }

        Get.to(
              () => CatalogScreen(
            doctors: false,
            categoryId: categoryId,
            categoryName: category?.name,
          ),
          transition: Transition.rightToLeft,
        );
      }
    } else if (route.contains('booking') || route.contains('appointment')) {
      final bookingId = RegExp(r'(?:bookings?|appointments?)/([^/?#]+)')
          .firstMatch(route)
          ?.group(1);

      if (bookingId != null && bookingId.isNotEmpty) {
        Get.to(
              () => BookingDetailsScreen(bookingId: bookingId),
          transition: Transition.rightToLeft,
        );
      } else {
        Get.to(
              () => const BookingsScreen(),
          transition: Transition.rightToLeft,
        );
      }
    } else if (route.contains('notification')) {
      Get.to(
            () => const NotificationsScreen(),
        transition: Transition.rightToLeft,
      );
    } else if (route == 'home' || route == 'main' || route == 'root') {
      // The home screen is already visible; no extra route is needed.
      return;
    } else if (route.contains('place') ||
        route.contains('clinic') ||
        route.contains('about') ||
        route.contains('details')) {
      Get.to(
            () => PlaceDetailsScreen(
          initialPlace: Map<String, dynamic>.from(widget.place),
        ),
        transition: Transition.rightToLeft,
      );
    } else {
      // A same-domain URL may be a public landing page rather than an app route.
      // Do not pass a complete https URL to Get.toNamed; open it in the browser.
      if (isHttp && isSameHost && uri != null) {
        try {
          final opened = await launchUrl(
            uri,
            mode: LaunchMode.externalApplication,
          );
          if (!opened && mounted) {
            Get.snackbar(
              'تعذّر فتح البانر',
              'لم يتمكن التطبيق من فتح الرابط المرسل من الخادم.',
              snackPosition: SnackPosition.BOTTOM,
            );
          }
        } catch (e) {
          debugPrint('Could not open same-host banner URL: $value ($e)');
          if (mounted) {
            Get.snackbar(
              'تعذّر فتح البانر',
              'تحققي من الرابط المرسل من الخادم ثم حاولي مرة أخرى.',
              snackPosition: SnackPosition.BOTTOM,
            );
          }
        }
      } else {
        // Support a custom named route if the backend sends one.
        final namedRoute = _normalizeBannerRoute(value);
        try {
          Get.toNamed(namedRoute, preventDuplicates: false);
        } catch (e) {
          debugPrint('Unknown banner route: $value ($e)');
          if (mounted) {
            Get.snackbar(
              'الرابط غير مدعوم',
              'وجهة هذا البانر غير معروفة داخل التطبيق.',
              snackPosition: SnackPosition.BOTTOM,
            );
          }
        }
      }
    }
  }

  String _normalizeBannerRoute(String value) {
    final route = value.trim().toLowerCase().replaceAll(' ', '_');
    const aliases = <String, String>{
      'home_screen': '/home',
      'main_screen': '/home',
      'services_screen': '/services',
      'service_details': '/services',
      'service_details_screen': '/services',
      'catalog_screen': '/services',
      'categories_screen': '/categories',
      'category_screen': '/categories',
      'category_details': '/categories',
      'category_details_screen': '/categories',
      'doctors_screen': '/staff',
      'staff_screen': '/staff',
      'live_queue': '/queue',
      'queue_screen': '/queue',
      'bookings_screen': '/bookings',
      'notifications_screen': '/notifications',
      'place_details': '/places',
      'place_details_screen': '/places',
      'clinic_details': '/places',
      'clinic_details_screen': '/places',
      'best_visit_time': '/insights/busy-hours',
    };
    return aliases[route] ?? value;
  }

  @override
  Widget build(BuildContext context) {
    final defaultTitle = _readText(
      widget.place,
      ['headline', 'tagline'],
      'رعايتك الصحية تبدأ بموعد مناسب',
    );
    final count = widget.banners.isEmpty ? 1 : widget.banners.length;

    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: SizedBox(
            height: 182,
            width: double.infinity,
            child: PageView.builder(
              controller: _pageController,
              itemCount: count,
              onPageChanged: (index) => setState(() => _currentPage = index),
              itemBuilder: (context, index) {
                final banner = widget.banners.isEmpty
                    ? <String, dynamic>{}
                    : _rawBanner(widget.banners[index]);
                final image = _bannerImage(banner);
                final title = _readText(
                  banner,
                  ['title', 'title_ar', 'headline', 'name'],
                  defaultTitle,
                );
                final subtitle = _readText(
                  banner,
                  ['subtitle', 'description', 'description_ar'],
                  'تصفحي الخدمات الطبية واحجزي موعدك بسهولة.',
                );
                final link = _bannerLink(banner);
                debugPrint(
                  '[MyDoctor banner] keys=${banner.keys.toList()} link=$link',
                );

                return Material(
                  color: const Color(0xFFE5F3F0),
                  child: InkWell(
                    onTap: link.isEmpty ? null : () => _openBannerLink(link),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (image.isNotEmpty)
                          Image.network(
                            image,
                            fit: BoxFit.contain,
                            alignment: Alignment.center,
                            webHtmlElementStrategy:
                            WebHtmlElementStrategy.prefer,
                            errorBuilder: (_, __, ___) => Image.asset(
                              'assets/images/dori_medical_banner.png',
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) =>
                                  _BannerFallback(title: title, subtitle: subtitle),
                            ),
                          )
                        else
                          Image.asset(
                            'assets/images/dori_medical_banner.png',
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) =>
                                _BannerFallback(title: title, subtitle: subtitle),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        if (widget.banners.length > 1) ...[
          const SizedBox(height: 9),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(widget.banners.length, (index) {
              final active = index == _currentPage;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOut,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: active ? 19 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: active ? const Color(0xFF238778) : const Color(0xFFCCDAD7),
                  borderRadius: BorderRadius.circular(10),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }
}

class _BannerFallback extends StatelessWidget {
  const _BannerFallback({required this.title, required this.subtitle});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF238778), Color(0xFF243B3A)],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.health_and_safety_rounded,
              color: Color(0xFFB7FBED), size: 24),
          const SizedBox(height: 8),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 11,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _ClinicStatusCard extends StatefulWidget {
  const _ClinicStatusCard({
    required this.place,
    this.reviews = const <ApiItem>[],
  });

  final Map<String, dynamic> place;
  final List<ApiItem> reviews;

  @override
  State<_ClinicStatusCard> createState() => _ClinicStatusCardState();
}

class _ClinicStatusCardState extends State<_ClinicStatusCard> {
  late Future<Map<String, dynamic>> _ratingFuture;

  @override
  void initState() {
    super.initState();
    _ratingFuture = _loadRating();
  }

  Future<Map<String, dynamic>> _loadRating() async {
    final response = await ApiClient.instance.get(
      ApiSettings.reviews,
      authenticated: false,
    );

    final result = <String, dynamic>{};
    final possibleMeta = <dynamic>[
      response['meta'],
      response['data'] is Map ? (response['data'] as Map)['meta'] : null,
      response['data'] is Map ? (response['data'] as Map)['stats'] : null,
      response['data'],
    ];

    void copySummary(dynamic source, [int depth = 0]) {
      if (depth > 7 || source == null) return;
      if (source is List) {
        for (final entry in source) {
          copySummary(entry, depth + 1);
        }
        return;
      }
      if (source is! Map) return;
      final map = Map<String, dynamic>.from(source);
      for (final key in [
        'average', 'average_rating', 'rating_average', 'avg',
        'reviews_average', 'avg_rating', 'average_stars', 'avg_stars',
        'stars_average', 'stars_avg', 'overall_rating', 'rating', 'score',
        'count', 'total', 'reviews_count', 'rating_count', 'review_count',
        'total_reviews',
      ]) {
        if (map[key] != null && result[key] == null) result[key] = map[key];
      }
      // API revisions may nest rating summaries under statistics, aggregates,
      // review_summary, or another envelope. Inspect nested maps instead of
      // depending on one particular wrapper name.
      for (final entry in map.entries) {
        if (entry.value is Map) copySummary(entry.value, depth + 1);
      }
    }

    for (final source in possibleMeta) {
      copySummary(source);
    }

    // Some API response shapes return the summary in a nested meta object;
    // others return only the list of reviews. Use the real ratings to derive
    // an average when the server does not supply meta.average explicitly.
    final metaAverage = _extractAverage(result);
    if (metaAverage.isEmpty) {
      final ratings = <double>[];
      void collect(dynamic value, [int depth = 0]) {
        if (depth > 6 || value == null) return;
        if (value is List) {
          for (final item in value) {
            collect(item, depth + 1);
          }
          return;
        }
        if (value is Map) {
          final map = Map<String, dynamic>.from(value);
          final direct = map['rating'] ?? map['stars'] ?? map['score'];
          final parsed = _numericRating(direct);
          if (parsed != null && parsed > 0 && parsed <= 5) {
            ratings.add(parsed);
          }
          for (final entry in map.entries) {
            if (entry.value is Map || entry.value is List) {
              collect(entry.value, depth + 1);
            }
          }
        }
      }
      collect(response['data']);
      if (ratings.isNotEmpty) {
        final average = ratings.reduce((a, b) => a + b) / ratings.length;
        result['average'] = average;
        result['count'] = ratings.length;
      }
    }

    return result;
  }

  @override
  Widget build(BuildContext context) {
    final openValue = _firstPresent([
      widget.place['open_now'],
      widget.place['is_open'],
      widget.place['isOpen'],
      widget.place['clinic_open'],
      widget.place['is_currently_open'],
    ]);
    final isOpen = _asNullableBool(openValue);
    final directRating = _ratingText(widget.place);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFDCEFEA)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF243B3A).withValues(alpha: .035),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Icon(
                  isOpen == true
                      ? Icons.check_circle_rounded
                      : isOpen == false
                      ? Icons.schedule_rounded
                      : Icons.info_outline_rounded,
                  size: 18,
                  color: isOpen == true
                      ? const Color(0xFF21865D)
                      : isOpen == false
                      ? const Color(0xFFB76E70)
                      : const Color(0xFF718583),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    isOpen == true
                        ? 'العيادة مفتوحة الآن'
                        : isOpen == false
                        ? 'العيادة مغلقة الآن'
                        : 'حالة الدوام غير متاحة',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isOpen == true
                          ? const Color(0xFF21865D)
                          : isOpen == false
                          ? const Color(0xFFB76E70)
                          : const Color(0xFF718583),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 1,
            height: 26,
            color: const Color(0xFFDCEFEA),
            margin: const EdgeInsets.symmetric(horizontal: 11),
          ),
          FutureBuilder<Map<String, dynamic>>(
            future: _ratingFuture,
            builder: (context, snapshot) {
              final meta = snapshot.data ?? const <String, dynamic>{};
              final homeAverage = _ratingFromHomeReviews();
              final metaAverage = _ratingFromMeta(meta);
              final average = directRating.isNotEmpty
                  ? directRating
                  : homeAverage.isNotEmpty
                  ? homeAverage
                  : metaAverage;
              final ratingLabel = average.isNotEmpty
                  ? average
                  : snapshot.connectionState == ConnectionState.waiting
                  ? '...'
                  : snapshot.hasError
                  ? 'غير متاح'
                  : 'لا توجد تقييمات';
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.star_rounded,
                      color: Color(0xFFC39436), size: 18),
                  const SizedBox(width: 4),
                  Text(
                    ratingLabel,
                    style: const TextStyle(
                      color: Color(0xFF243B3A),
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(width: 3),
                  const Text(
                    'التقييم',
                    style: TextStyle(
                      color: Color(0xFF718583),
                      fontSize: 10,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  String _ratingFromHomeReviews() {
    final values = <double>[];

    double? readRating(dynamic source, [int depth = 0]) {
      if (source == null || depth > 5) return null;
      if (source is List) {
        for (final entry in source) {
          final found = readRating(entry, depth + 1);
          if (found != null) return found;
        }
        return null;
      }
      if (source is! Map) return _numericRating(source);

      final map = Map<String, dynamic>.from(source);
      for (final key in [
        'rating', 'stars', 'score', 'rating_value', 'review_rating',
        'stars_count', 'value',
      ]) {
        final value = map[key];
        if (value == null) continue;
        final parsed = _numericRating(value);
        if (parsed != null && parsed > 0 && parsed <= 5) return parsed;
      }
      for (final key in [
        'review', 'review_data', 'ratings', 'rating_details', 'feedback',
      ]) {
        final found = readRating(map[key], depth + 1);
        if (found != null) return found;
      }
      return null;
    }

    for (final review in widget.reviews) {
      final parsed = readRating(review.raw);
      if (parsed != null && parsed > 0 && parsed <= 5) values.add(parsed);
    }

    if (values.isEmpty) return '';
    final average = values.reduce((a, b) => a + b) / values.length;
    // The Home feed may include only the latest few reviews; show their
    // average as a fallback without implying this is the total review count.
    return average.toStringAsFixed(1);
  }

  String _ratingFromMeta(Map<String, dynamic> meta) {
    final average = _extractAverage(meta);
    if (average.isEmpty) return '';

    final count = meta['count'] ?? meta['reviews_count'] ??
        meta['review_count'] ?? meta['rating_count'] ?? meta['total'];
    if (count == null || count is Map || count is List ||
        count.toString().trim().isEmpty || count.toString() == 'null') {
      return average;
    }
    return '$average ($count)';
  }
}

double? _numericRating(dynamic value) {
  if (value is Map) {
    value = value['average'] ?? value['avg'] ?? value['value'] ??
        value['score'] ?? value['rating'];
  }
  if (value is num) {
    final number = value.toDouble();
    return number.isFinite ? number : null;
  }
  if (value is String) {
    final match = RegExp(r'\d+(?:[.,]\d+)?').firstMatch(value.trim());
    if (match == null) return null;
    return double.tryParse(match.group(0)!.replaceAll(',', '.'));
  }
  return null;
}

String _extractAverage(Map<String, dynamic> source) {
  dynamic raw;
  for (final key in [
    'average', 'average_rating', 'rating_average', 'avg',
    'reviews_average', 'avg_rating', 'average_stars', 'avg_stars',
    'stars_average', 'stars_avg', 'overall_rating', 'rating', 'score',
  ]) {
    if (source[key] != null) {
      raw = source[key];
      final number = _numericRating(raw);
      if (number != null && number > 0 && number <= 5) {
        return number.toStringAsFixed(1);
      }
    }
  }
  return '';
}

String _absoluteImageUrl(String value) {
  final image = value.trim();
  if (image.isEmpty || image.toLowerCase() == 'null') return '';
  final parsed = Uri.tryParse(image);
  if (parsed != null && parsed.hasScheme &&
      (parsed.scheme == 'https' || parsed.scheme == 'http')) {
    // Keep valid absolute image URLs as provided by the API.
    return parsed.toString();
  }
  final origin = Uri.parse(ApiSettings.baseUrl).origin;
  final path = image.startsWith('/') ? image : '/$image';
  return Uri.parse('$origin$path').toString().replaceAll(' ', '%20');
}

class _BestVisitTimeCard extends StatelessWidget {
  const _BestVisitTimeCard();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(21),
      child: InkWell(
        borderRadius: BorderRadius.circular(21),
        onTap: () => Get.to(
              () => const  BusyHoursScreen(),
          transition: Transition.rightToLeft,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFFDBF7), Color(0xB3AFFFFE)],
            ),
            borderRadius: BorderRadius.circular(21),
          ),
          child: const Row(
            children: [
              Icon(Icons.insights_rounded,
                  color: Color(0xFF873D5D), size: 30),
              SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'أفضل وقت للزيارة',
                      style: TextStyle(
                        color: Color(0xFF243B3A),
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'اكتشفي الأوقات الأقل ازدحامًا داخل العيادة',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Color(0xFF718583),
                        fontSize: 10,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded,
                  color: Color(0xFF873D5D)),
            ],
          ),
        ),
      ),
    );
  }
}


class BusyHoursScreen extends StatefulWidget {
  const BusyHoursScreen({super.key});

  @override
  State<BusyHoursScreen> createState() => _BusyHoursScreenState();
}

class _BusyHoursScreenState extends State<BusyHoursScreen> {
  static const Color _background = Color(0xFFF7FFFC);
  static const Color _green = Color(0xFF238778);
  static const Color _mint = Color(0xFFB7FBED);
  static const Color _ink = Color(0xFF243B3A);
  static const Color _muted = Color(0xFF718583);
  static const Color _border = Color(0xFFDCEFEA);
  static const Color _pink = Color(0xFFFACBEF);

  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<Map<String, dynamic>> _load() async {
    final response = await ApiClient.instance.get(
      ApiSettings.busyHours,
      authenticated: false,
    );

    dynamic value = response['data'];

    // التعامل مع أغلفة الاستجابة المتداخلة دون تغيير مصدر البيانات.
    for (var i = 0; i < 5; i++) {
      if (value is Map && value['data'] is Map) {
        value = value['data'];
      } else {
        break;
      }
    }

    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }

    return <String, dynamic>{};
  }

  Future<void> _refresh() async {
    setState(() {
      _future = _load();
    });

    try {
      await _future;
    } catch (_) {
      // يعرض FutureBuilder حالة الخطأ للمستخدمة.
    }
  }

  String _text(dynamic value, [String fallback = '']) {
    if (value == null) return fallback;

    if (value is Map) {
      return _text(
        value['label'] ??
            value['formatted'] ??
            value['time'] ??
            value['title'] ??
            value['name'] ??
            value['day'],
        fallback,
      );
    }

    final result = value.toString().trim();

    if (result.isEmpty || result.toLowerCase() == 'null') {
      return fallback;
    }

    return result;
  }

  double _level(dynamic value) {
    if (value is num) {
      return (value / (value > 1 ? 100 : 1))
          .clamp(0.0, 1.0)
          .toDouble();
    }

    if (value is String) {
      final parsed = double.tryParse(
        value.replaceAll('%', '').trim(),
      );

      if (parsed != null) {
        return (parsed / (parsed > 1 ? 100 : 1))
            .clamp(0.0, 1.0)
            .toDouble();
      }
    }

    return 0.35;
  }

  Color _crowdColor(double level) {
    if (level < 0.20) return const Color(0xFFBDE8C7);
    if (level < 0.40) return const Color(0xFFD5E8C9);
    if (level < 0.60) return const Color(0xFFF2D7A6);
    if (level < 0.80) return const Color(0xFFEBA08A);
    return const Color(0xFFEF7278);
  }

  String _crowdLabel(double level) {
    if (level < 0.20) return 'هادئ جدًا';
    if (level < 0.40) return 'هادئ';
    if (level < 0.60) return 'متوسط';
    if (level < 0.80) return 'مزدحم';
    return 'مزدحم جدًا';
  }

  List<Map<String, dynamic>> _mapList(dynamic value) {
    if (value is! List) return <Map<String, dynamic>>[];

    return value
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  List<dynamic> _list(dynamic value) {
    return value is List ? value : const <dynamic>[];
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _background,
        appBar: AppBar(
          backgroundColor: _background,
          foregroundColor: _ink,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text(
            'أفضل وقت للزيارة',
            style: TextStyle(
              color: _ink,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          actions: [
            IconButton(
              tooltip: 'تحديث البيانات',
              onPressed: _refresh,
              icon: const Icon(Icons.refresh_rounded),
            ),
            const SizedBox(width: 4),
          ],
        ),
        body: FutureBuilder<Map<String, dynamic>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const _BusyHoursLoading();
            }

            if (snapshot.hasError) {
              return _BusyHoursError(onRetry: _refresh);
            }

            final data = snapshot.data ?? <String, dynamic>{};

            final now = data['now'];
            final nowLabel = now is Map
                ? _text(
              now['label'] ??
                  now['description'] ??
                  now['status'] ??
                  now['message'],
            )
                : _text(now);

            final bestTimes = _list(data['best_times']);
            final grid = _mapList(data['grid']);

            final firstDayHours = grid.isNotEmpty
                ? _mapList(grid.first['hours'])
                : <Map<String, dynamic>>[];

            final hourLabels = firstDayHours.map((hour) {
              return _text(
                hour['label'] ?? hour['time'] ?? hour['hour'],
                '—',
              );
            }).toList();

            return RefreshIndicator(
              color: _green,
              backgroundColor: Colors.white,
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  _buildIntroCard(),
                  const SizedBox(height: 18),

                  _buildCurrentStatus(nowLabel),
                  const SizedBox(height: 26),

                  _buildSectionHeader(
                    icon: Icons.spa_rounded,
                    title: 'أهدأ الأوقات',
                    subtitle: 'الأوقات المقترحة لتقليل الانتظار',
                  ),
                  const SizedBox(height: 13),

                  if (bestTimes.isEmpty)
                    const _BusyHoursEmptyCard(
                      icon: Icons.schedule_rounded,
                      title: 'لا توجد أوقات مقترحة',
                      description:
                      'ستظهر هنا الأوقات الأنسب عند توفر بيانات من الخادم.',
                    )
                  else
                    _buildBestTimes(bestTimes),

                  const SizedBox(height: 27),

                  _buildSectionHeader(
                    icon: Icons.grid_view_rounded,
                    title: 'خريطة الازدحام الأسبوعية',
                    subtitle: 'قارني مستوى الازدحام حسب اليوم والساعة',
                  ),
                  const SizedBox(height: 13),

                  if (grid.isEmpty)
                    const _BusyHoursEmptyCard(
                      icon: Icons.calendar_view_week_rounded,
                      title: 'لا توجد بيانات للخريطة',
                      description:
                      'لا تتوفر حاليًا معلومات كافية لعرض الازدحام الأسبوعي.',
                    )
                  else
                    _buildHeatmap(grid, hourLabels),

                  const SizedBox(height: 13),
                  _buildLegend(),

                  const SizedBox(height: 18),

                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF7F2),
                      borderRadius: BorderRadius.circular(17),
                      border: Border.all(color: _border),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          color: _green,
                          size: 20,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'تعتمد هذه المؤشرات على البيانات التي يوفرها النظام، '
                                'وقد يتغير الازدحام الفعلي خلال اليوم.',
                            style: TextStyle(
                              color: _ink,
                              fontSize: 11,
                              height: 1.7,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildIntroCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Color(0xFFE3F8F0),
            Colors.white,
          ],
        ),
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          Container(
            width: 53,
            height: 53,
            decoration: BoxDecoration(
              color: _mint.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(17),
            ),
            child: const Icon(
              Icons.insights_rounded,
              color: _green,
              size: 28,
            ),
          ),
          const SizedBox(width: 13),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'خطّطي لزيارتك بسهولة',
                  style: TextStyle(
                    color: _ink,
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'تعرّفي على الأوقات الأقل ازدحامًا '
                      'واختاري الوقت الأنسب لكِ.',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 11,
                    height: 1.7,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentStatus(String nowLabel) {
    final hasStatus = nowLabel.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: _ink.withValues(alpha: 0.035),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 45,
            height: 45,
            decoration: BoxDecoration(
              color: const Color(0xFFFBE9F1),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.access_time_filled_rounded,
              color: Color(0xFFAA6584),
              size: 23,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'حالة الازدحام الحالية',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  hasStatus ? nowLabel : 'لا تتوفر حالة مباشرة الآن',
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              color: hasStatus ? _green : _muted.withValues(alpha: 0.5),
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 38,
          decoration: BoxDecoration(
            color: _green,
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        const SizedBox(width: 10),
        Container(
          width: 39,
          height: 39,
          decoration: BoxDecoration(
            color: _mint.withValues(alpha: 0.48),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: _green, size: 21),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 10,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBestTimes(List<dynamic> bestTimes) {
    return Column(
      children: bestTimes.asMap().entries.map((entry) {
        final item = entry.value;
        final label = _text(item);
        final detail = item is Map
            ? _text(item['description'] ?? item['hint'] ?? item['subtitle'])
            : '';

        final time = item is Map
            ? _text(item['time'] ?? item['label'] ?? item['title'])
            : label;

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _border),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFE6F7EF),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.schedule_rounded,
                  color: _green,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      time.isEmpty ? label : time,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if (detail.isNotEmpty && detail != time) ...[
                      const SizedBox(height: 5),
                      Text(
                        detail,
                        style: const TextStyle(
                          color: _muted,
                          fontSize: 10,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE4F5EB),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle_outline_rounded,
                      size: 13,
                      color: _green,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'مقترح',
                      style: TextStyle(
                        color: _green,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildHeatmap(
      List<Map<String, dynamic>> grid,
      List<String> hourLabels,
      ) {
    final maxHours = grid.fold<int>(0, (maximum, day) {
      return _mapList(day['hours']).length > maximum
          ? _mapList(day['hours']).length
          : maximum;
    });

    final labels = hourLabels.length >= maxHours
        ? hourLabels.take(maxHours).toList()
        : List.generate(
      maxHours,
          (index) => index < hourLabels.length
          ? hourLabels[index]
          : '—',
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 15, 12, 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: _ink.withValues(alpha: 0.025),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.calendar_month_rounded,
                color: _green,
                size: 19,
              ),
              const SizedBox(width: 7),
              const Expanded(
                child: Text(
                  'مستوى الازدحام حسب الساعة',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                '${grid.length} أيام',
                style: const TextStyle(
                  color: _muted,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          const Divider(color: _border, height: 1),
          const SizedBox(height: 12),

          // التمرير الأفقي يحافظ على وضوح الخلايا في الشاشات الصغيرة.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const SizedBox(width: 64),
                    ...labels.map(
                          (label) => SizedBox(
                        width: 27,
                        child: Center(
                          child: Text(
                            label,
                            maxLines: 1,
                            style: const TextStyle(
                              color: _muted,
                              fontSize: 8,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),

                ...grid.map((day) {
                  final dayName = _text(
                    day['label'] ??
                        day['day_label'] ??
                        day['day'] ??
                        day['name'],
                    'اليوم',
                  );

                  final hours = _mapList(day['hours']);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 64,
                          child: Text(
                            dayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _ink,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        ...hours.map((hour) {
                          final rawLevel = hour['level'] ??
                              hour['crowd'] ??
                              hour['value'] ??
                              hour['busy_level'];

                          final level = _level(rawLevel);
                          final color = _crowdColor(level);

                          return Tooltip(
                            message:
                            '$dayName - ${_text(hour['label'] ?? hour['time'] ?? hour['hour'], 'الوقت غير محدد')}\n${_crowdLabel(level)}',
                            child: Container(
                              width: 23,
                              height: 25,
                              margin: const EdgeInsets.symmetric(
                                horizontal: 2,
                              ),
                              decoration: BoxDecoration(
                                color: color,
                                borderRadius: BorderRadius.circular(7),
                                border: Border.all(
                                  color: color.withValues(alpha: 0.7),
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegend() {
    final items = [
      (const Color(0xFFBDE8C7), 'هادئ جدًا'),
      (const Color(0xFFD5E8C9), 'هادئ'),
      (const Color(0xFFF2D7A6), 'متوسط'),
      (const Color(0xFFEBA08A), 'مزدحم'),
      (const Color(0xFFEF7278), 'مزدحم جدًا'),
    ];

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: _border),
      ),
      child: Wrap(
        alignment: WrapAlignment.start,
        spacing: 12,
        runSpacing: 11,
        children: items.map((item) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: item.$1,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 5),
              Text(
                item.$2,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _BusyHoursLoading extends StatelessWidget {
  const _BusyHoursLoading();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(
            color: Color(0xFF238778),
            strokeWidth: 3,
          ),
          SizedBox(height: 16),
          Text(
            'جاري تحميل أوقات الزيارة...',
            style: TextStyle(
              color: Color(0xFF718583),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _BusyHoursError extends StatelessWidget {
  const _BusyHoursError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(23),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all( color: Color(0xFFDCEFEA)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 65,
                height: 65,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF7F2),
                  borderRadius: BorderRadius.circular(21),
                ),
                child: const Icon(
                  Icons.cloud_off_rounded,
                  color: Color(0xFF238778),
                  size: 31,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'تعذّر تحميل أوقات الزيارة',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF243B3A),
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'تحققي من الاتصال بالإنترنت ثم حاولي مرة أخرى.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF718583),
                  fontSize: 12,
                  height: 1.7,
                ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('إعادة المحاولة'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF238778),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 13,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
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

class _BusyHoursEmptyCard extends StatelessWidget {
  const _BusyHoursEmptyCard({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 24,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all( color: Color(0xFFDCEFEA)),
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF7F2),
              borderRadius: BorderRadius.circular(17),
            ),
            child: Icon(
              icon,
              color: const Color(0xFF238778),
              size: 25,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF243B3A),
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFF718583),
              fontSize: 11,
              height: 1.7,
            ),
          ),
        ],
      ),
    );
  }
}

bool? _asNullableBool(dynamic value) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final v = value.trim().toLowerCase();
    if (['true', '1', 'yes', 'open', 'opened'].contains(v)) return true;
    if (['false', '0', 'no', 'closed', 'close'].contains(v)) return false;
  }
  return null;
}

dynamic _firstPresent(List<dynamic> values) {
  for (final value in values) {
    if (value != null && value.toString().trim().isNotEmpty && value.toString() != 'null') {
      return value;
    }
  }
  return null;
}

String _ratingText(Map<String, dynamic> place) {
  dynamic value;
  dynamic count;

  void search(Map<String, dynamic> source, [int depth = 0]) {
    if (depth > 5 || value != null) return;

    for (final key in [
      'average_rating',
      'rating_average',
      'reviews_average',
      'avg_rating',
      'average_stars',
      'avg_stars',
      'stars_average',
      'average',
      'rating',
      'score',
    ]) {
      final candidate = source[key];
      if (candidate == null) continue;

      final parsed = _numericRating(candidate);
      if (parsed != null && parsed > 0 && parsed <= 5) {
        value = candidate;
        if (candidate is Map) {
          count ??= candidate['count'] ??
              candidate['reviews_count'] ??
              candidate['review_count'] ??
              candidate['total'];
        }
        break;
      }
    }

    count ??= source['reviews_count'] ??
        source['review_count'] ??
        source['rating_count'] ??
        source['reviews_total'] ??
        source['total_reviews'];

    if (value != null) return;

    for (final key in [
      'rating_summary',
      'review_summary',
      'ratings',
      'reviews',
      'stats',
      'statistics',
      'meta',
      'data',
      'place',
    ]) {
      final nested = source[key];
      if (nested is Map) {
        search(Map<String, dynamic>.from(nested), depth + 1);
      }
      if (value != null) return;
    }
  }

  search(place);
  final number = _numericRating(value);
  if (number == null || number <= 0 || number > 5) return '';

  final formatted = number.toStringAsFixed(1);
  if (count != null &&
      count.toString().trim().isNotEmpty &&
      count.toString() != 'null') {
    return '$formatted ($count)';
  }
  return formatted;
}

String _findBannerImage(List<dynamic> candidates) {
  String from(dynamic value, [int depth = 0]) {
    if (depth > 5 || value == null) return '';
    if (value is String) {
      final text = value.trim();
      if (text.isEmpty || text.toLowerCase() == 'null') return '';
      return text;
    }
    if (value is List) {
      for (final item in value) {
        final found = from(item, depth + 1);
        if (found.isNotEmpty) return found;
      }
    }
    if (value is Map) {
      for (final key in const ['url', 'image_url', 'original_url', 'original', 'src', 'path', 'full_url', 'download_url', 'thumbnail_url']) {
        final found = from(value[key], depth + 1);
        if (found.isNotEmpty) return found;
      }
      for (final key in const ['data', 'attributes', 'image', 'media', 'file', 'thumbnail']) {
        final found = from(value[key], depth + 1);
        if (found.isNotEmpty) return found;
      }
    }
    return '';
  }
  for (final candidate in candidates) {
    final found = from(candidate);
    if (found.isNotEmpty) return found;
  }
  return '';
}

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
                const Icon(Icons.chevron_right_rounded, size: 18),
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
      width: 75,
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
                    webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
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
// شبكة الخدمات - عمودان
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
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 12) / 2;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: items.map((item) {
            return SizedBox(
              width: width,
              child: _ServiceGridCard(
                item: item,
                onTap: () => onTap(item),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _ServiceGridCard extends StatelessWidget {
  const _ServiceGridCard({
    required this.item,
    required this.onTap,
  });

  final ApiItem item;
  final VoidCallback onTap;

  String? _duration(dynamic value) {
    if (value == null) return null;

    if (value is Map) {
      final label = value['label'] ??
          value['formatted'] ??
          value['duration_label'];

      if (label != null && label.toString().trim().isNotEmpty) {
        return label.toString().trim();
      }

      value = value['minutes'] ?? value['duration'];
    }

    if (value is num) {
      final number =
      value % 1 == 0 ? value.toInt().toString() : value.toString();
      return '$number دقيقة';
    }

    final text = value.toString().trim();

    if (text.isEmpty || text.toLowerCase() == 'null') {
      return null;
    }

    return text;
  }

  @override
  Widget build(BuildContext context) {
    final duration = _duration(
      item.raw['duration_label'] ??
          item.raw['duration'] ??
          item.raw['duration_minutes'],
    );

    final price = item.price.trim();
    final subtitle = item.subtitle.trim();

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(21),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(21),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(21),
            border: Border.all(color: const Color(0xFFDCEFEA)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF243B3A).withValues(alpha: .035),
                blurRadius: 13,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 116,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (item.image.trim().isNotEmpty)
                      Image.network(
                        item.image,
                        webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                        const _ServiceImageFallback(),
                      )
                    else
                      const _ServiceImageFallback(),

                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(11, 11, 11, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF243B3A),
                        fontSize: 13,
                        height: 1.35,
                        fontWeight: FontWeight.w900,
                      ),
                    ),

                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF718583),
                          fontSize: 10,
                        ),
                      ),
                    ],

                    if (duration != null) ...[
                      const SizedBox(height: 7),
                      Row(
                        children: [
                          const Icon(
                            Icons.schedule_rounded,
                            size: 13,
                            color: Color(0xFF718583),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              duration,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF718583),
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: price.isNotEmpty
                              ? Text(
                            price,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF238778),
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                            ),
                          )
                              : const SizedBox.shrink(),
                        ),
                        Material(
                          color: const Color(0xFF238778),
                          borderRadius: BorderRadius.circular(11),
                          child: InkWell(
                            onTap: onTap,
                            borderRadius: BorderRadius.circular(11),
                            child: const SizedBox(
                              width: 34,
                              height: 32,
                              child: Icon(Icons.add_rounded, color: Colors.white, size: 22),
                            ),
                          ),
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
                      webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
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
                      Icons.chevron_right_rounded,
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

class _QueueSummary extends StatefulWidget {
  const _QueueSummary({
    required this.fallbackQueue,
    required this.onTap,
  });

  final Map<String, dynamic> fallbackQueue;
  final VoidCallback onTap;

  @override
  State<_QueueSummary> createState() => _QueueSummaryState();
}

class _QueueSummaryState extends State<_QueueSummary> {
  Timer? _refreshTimer;
  Map<String, dynamic> _data = {};
  bool _loading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _data = Map<String, dynamic>.from(widget.fallbackQueue);
    _loadQueue();
    _refreshTimer = Timer.periodic(const Duration(seconds: 25), (_) {
      _loadQueue(silent: true);
    });
  }

  @override
  void didUpdateWidget(covariant _QueueSummary oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.fallbackQueue != widget.fallbackQueue && _data.isEmpty) {
      _data = Map<String, dynamic>.from(widget.fallbackQueue);
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Map<String, dynamic> _unwrap(dynamic response) {
    dynamic value = response is Map ? response['data'] : null;
    for (var i = 0; i < 5; i++) {
      if (value is Map &&
          value['data'] is Map &&
          value.keys.every((key) =>
              ['data', 'meta', 'message', 'success', 'status'].contains('$key'))) {
        value = value['data'];
      } else {
        break;
      }
    }
    return value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
  }

  Future<void> _loadQueue({bool silent = false}) async {
    if (!silent && mounted) setState(() => _loading = true);
    try {
      final response = await ApiClient.instance.get(
        ApiSettings.queue,
        authenticated: false,
      );
      final data = _unwrap(response);
      if (!mounted) return;
      setState(() {
        if (data.isNotEmpty) {
          _data = data;
        } else if (_data.isEmpty) {
          _data = Map<String, dynamic>.from(widget.fallbackQueue);
        }
        _loading = false;
        _error = '';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (_data.isEmpty) {
          _data = Map<String, dynamic>.from(widget.fallbackQueue);
        }
        _loading = false;
        _error = e.toString();
      });
    }
  }

  dynamic _findValue(List<String> keys, [dynamic source, int depth = 0]) {
    if (depth > 7) return null;
    if (source == null) {
      if (depth == 0) {
        source = _data;
      } else {
        return null;
      }
    }
    if (source is Map) {
      for (final key in keys) {
        final value = source[key];
        if (value != null) return value;
      }
      for (final key in [
        'queue', 'board', 'queue_state', 'stats', 'summary',
        'data', 'current', 'ticket', 'serving',
      ]) {
        final value = source[key];
        final found = _findValue(keys, value, depth + 1);
        if (found != null) return found;
      }
    } else if (source is List) {
      for (final item in source) {
        final found = _findValue(keys, item, depth + 1);
        if (found != null) return found;
      }
    }
    return null;
  }

  String _display(dynamic value, {required String fallback, bool count = false}) {
    if (value == null) return fallback;
    if (value is List) {
      if (value.isEmpty) return fallback;
      if (count) return '${value.length}';
      for (final entry in value) {
        final text = _display(entry, fallback: '');
        if (text.isNotEmpty && text != '[]' && text != '{}') return text;
      }
      return fallback;
    }
    if (value is Map) {
      for (final key in [
        'label', 'number', 'ticket_number', 'now_serving_label',
        'current_number', 'formatted', 'display', 'value', 'name',
        'code', 'count', 'total', 'minutes', 'estimated_wait_minutes',
      ]) {
        final nested = value[key];
        if (nested != null && nested is! Map && nested is! List) {
          return _display(nested, fallback: fallback, count: count);
        }
      }
      for (final key in ['ticket', 'current', 'current_ticket', 'now_serving', 'serving']) {
        if (value[key] != null) {
          return _display(value[key], fallback: fallback, count: count);
        }
      }
      return fallback;
    }
    if (value is bool) return value ? 'نعم' : 'لا';

    final text = value.toString().trim();
    if (text.isEmpty ||
        text.toLowerCase() == 'null' ||
        text == '[]' ||
        text == '{}' ||
        text == 'null') {
      return fallback;
    }
    return text;
  }

  @override
  Widget build(BuildContext context) {
    final nowValue = _findValue([
      'now_serving_label', 'now_serving', 'serving_now',
      'current_number', 'current_ticket', 'currently_serving',
      'ticket_number', 'now',
    ]);
    final waitingValue = _findValue([
      'waiting_count', 'people_waiting', 'queue_length',
      'waiting_clients', 'total_waiting', 'waiting', 'ahead',
    ]);
    final waitValue = _findValue([
      'estimated_wait_minutes', 'expected_wait_minutes',
      'estimated_wait', 'wait_minutes', 'average_wait_minutes',
      'estimated_minutes',
    ]);
    final openValue = _findValue(['is_open', 'queue_open', 'open_now', 'active']);

    final now = _display(nowValue, fallback: '—');
    final waiting = _display(waitingValue, fallback: '0', count: true);
    final rawWait = _display(waitValue, fallback: '—');
    final wait = rawWait == '—' ||
        RegExp(r'دقيقة|دقائق|\bmin(?:ute)?s?\b|\bد\b', caseSensitive: false)
            .hasMatch(rawWait)
        ? rawWait
        : '$rawWait د';
    final isOpen = _asNullableBool(openValue);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(23),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(23),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(23),
            border: Border.all(color: const Color(0xFFDCEFEA)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF243B3A).withValues(alpha: .045),
                blurRadius: 16,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 39,
                    height: 39,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE6F8F2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.confirmation_number_outlined,
                      color: Color(0xFF238778),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'متابعة الدور الحي',
                          style: TextStyle(
                            color: Color(0xFF243B3A),
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'تابعي دورك ووقت الانتظار المتوقع',
                          style: TextStyle(
                            color: Color(0xFF718583),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_ios_outlined,
                    color: Color(0xFF238778),
                    size: 18,
                  ),
                ],
              ),
              const SizedBox(height: 15),
              Row(
                children: [
                  _QueueMetric(
                    value: now,
                    label: 'يُخدم الآن',
                    icon: Icons.person_pin_circle_outlined,
                  ),
                  _QueueMetric(
                    value: waiting,
                    label: 'بانتظار الدور',
                    icon: Icons.groups_outlined,
                  ),
                  _QueueMetric(
                    value: wait,
                    label: 'وقت الانتظار',
                    icon: Icons.schedule_rounded,
                  ),
                ],
              ),
              if (isOpen != null || _loading || _error.isNotEmpty) ...[
                const SizedBox(height: 11),
                Row(
                  children: [
                    Icon(
                      isOpen == true
                          ? Icons.check_circle_rounded
                          : isOpen == false
                          ? Icons.info_outline_rounded
                          : _loading
                          ? Icons.sync_rounded
                          : Icons.info_outline_rounded,
                      size: 15,
                      color: isOpen == true
                          ? const Color(0xFF21865D)
                          : isOpen == false
                          ? const Color(0xFFB76E70)
                          : const Color(0xFF718583),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        isOpen == true
                            ? 'الدور مفتوح للاستقبال'
                            : isOpen == false
                            ? 'الدور غير متاح حاليًا'
                            : _loading
                            ? 'جاري تحديث حالة الدور'
                            : 'المعروض آخر بيانات وصلت من الخادم',
                        style: const TextStyle(
                          color: Color(0xFF718583),
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'تحديث الدور',
                      onPressed: () => _loadQueue(),
                      icon: const Icon(
                        Icons.refresh_rounded,
                        color: Color(0xFF238778),
                        size: 18,
                      ),
                    ),
                  ],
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
    this.icon,
  });

  final String value;
  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        constraints: const BoxConstraints(minHeight: 82),
        margin: const EdgeInsetsDirectional.only(start: 6),
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 11),
        decoration: BoxDecoration(
          color: const Color(0xFFF4FAF8),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE5F1ED)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: const Color(0xFF238778)),
              const SizedBox(height: 4),
            ],
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF243B3A),
                fontSize: 15,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF718583),
                fontSize: 9,
                height: 1.35,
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
    this.rating,
  });

  final String name;
  final String description;
  final dynamic rating;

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
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF243B3A),
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    if (rating != null && rating.toString().trim().isNotEmpty && rating.toString() != 'null') ...[
                      const Icon(Icons.star_rounded, size: 14, color: Color(0xFFC39436)),
                      const SizedBox(width: 3),
                      Text(
                        rating is Map
                            ? '${rating['average'] ?? rating['value'] ?? rating['score'] ?? ''}'
                            : rating.toString(),
                        style: const TextStyle(
                          color: Color(0xFFC39436),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ],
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
              'My Doctor • رعايتك الصحية أولويتنا',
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
