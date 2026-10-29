import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../getx_controller/catalog_getx_controller.dart';
import '../../models/api_item.dart';
import '../../utils/app_colors.dart';
import '../../widget/medical_card.dart';
import '../../widget/states.dart';
import 'service_details_screen.dart';
import 'staff_details_screen.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({
    super.key,
    required this.doctors,
    this.categoryId,
    this.categoryName,
    this.screenTitle,
    this.initialItems,
  });

  final bool doctors;
  final String? categoryId;
  final String? categoryName;
  final String? screenTitle;
  /// When supplied, show this exact Home section locally without another API
  /// request. This keeps featured and popular lists separate and responsive.
  final List<ApiItem>? initialItems;

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  static int _nextControllerId = 0;

  final TextEditingController _searchController = TextEditingController();
  late final String _controllerTag;
  late final CatalogGetxController _catalogController;
  String _selectedSortId = 'popular';

  static const List<_CatalogSortOption> _sortOptions = [
    _CatalogSortOption(
      id: 'popular', label: 'الأكثر طلبًا', subtitle: 'الخدمات الأكثر رواجًا',
      sort: 'popular', icon: Icons.local_fire_department_rounded,
    ),
    _CatalogSortOption(
      id: 'rating', label: 'الأعلى تقييمًا', subtitle: 'ابدئي بالخدمات الأعلى تقييمًا',
      sort: 'rating', order: 'desc', icon: Icons.star_rounded,
    ),
    _CatalogSortOption(
      id: 'price_asc', label: 'السعر الأقل أولًا', subtitle: 'من السعر الأقل إلى الأعلى',
      sort: 'price', order: 'asc', icon: Icons.south_rounded,
    ),
    _CatalogSortOption(
      id: 'duration_asc', label: 'الأقصر مدة', subtitle: 'الخدمات الأقل وقتًا أولًا',
      sort: 'duration', order: 'asc', icon: Icons.schedule_rounded,
    ),
    _CatalogSortOption(
      id: 'name', label: 'الاسم', subtitle: 'ترتيب أبجدي',
      sort: 'name', order: 'asc', icon: Icons.sort_by_alpha_rounded,
    ),
  ];

  _CatalogSortOption get _selectedSort => _sortOptions.firstWhere(
        (option) => option.id == _selectedSortId,
    orElse: () => _sortOptions.first,
  );

  @override
  void initState() {
    super.initState();

    // Every pushed catalog page gets its own controller. The main navigation
    // also keeps a CatalogScreen inside an IndexedStack; sharing one RxList
    // between that tab and pushed category/featured pages caused their results
    // to overwrite each other.
    _controllerTag = 'catalog-screen-${++_nextControllerId}';
    _catalogController = Get.put(
      CatalogGetxController(),
      tag: _controllerTag,
    );

    if (widget.doctors) {
      _catalogController.fetchDoctors();
    } else if (widget.initialItems != null) {
      // Section-specific screen: use the exact items received from Home.
      // No extra network call, and no shared RxList between sections.
      _catalogController.services.assignAll(widget.initialItems!);
      _catalogController.loadingServices.value = false;
      _catalogController.servicesError.value = '';
      _catalogController.error.value = '';
    } else {
      _catalogController.fetchServices(
        categoryId: widget.categoryId,
        categoryName: _effectiveCategoryName,
        sort: _selectedSort.sort,
        order: _selectedSort.order,
        fallbackIfEmpty: true,
      );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    if (Get.isRegistered<CatalogGetxController>(tag: _controllerTag)) {
      Get.delete<CatalogGetxController>(tag: _controllerTag, force: true);
    }
    super.dispose();
  }

  bool get _isSectionPage => !widget.doctors && widget.initialItems != null;

  bool get _isAllServicesPage {
    final name = (widget.categoryName ?? '').trim();
    return widget.categoryId == null &&
        const {'كل الخدمات', 'جميع الخدمات', 'جميع الخدمات الطبية'}
            .contains(name);
  }

  String? get _effectiveCategoryName => _isAllServicesPage
      ? null
      : widget.categoryName;

  void _searchServices(String query, CatalogGetxController controller) {
    if (_isSectionPage) {
      final needle = query.trim().toLowerCase();
      final source = widget.initialItems!;
      final filtered = needle.isEmpty
          ? source
          : source.where((item) => [
        item.name,
        item.description,
        item.subtitle,
        item.price,
      ].any((value) => value.toLowerCase().contains(needle))).toList();
      controller.services.assignAll(_sortSectionItems(filtered));
      controller.servicesError.value = '';
      controller.loadingServices.value = false;
      return;
    }

    controller.fetchServices(
      query: query,
      categoryId: widget.categoryId,
      categoryName: _effectiveCategoryName,
      sort: _selectedSort.sort,
      order: _selectedSort.order,
      force: true,
      fallbackIfEmpty: true,
    );
  }

  Future<void> _reload(CatalogGetxController controller) async {
    if (widget.doctors) {
      await controller.fetchDoctors(force: true);
    } else if (_isSectionPage) {
      _searchServices(_searchController.text, controller);
    } else {
      await controller.fetchServices(
        query: _searchController.text,
        categoryId: widget.categoryId,
        categoryName: _effectiveCategoryName,
        sort: _selectedSort.sort,
        order: _selectedSort.order,
        force: true,
        fallbackIfEmpty: true,
      );
    }
  }

  Future<void> _showSortSheet(CatalogGetxController controller) async {
    if (widget.doctors) return;

    final selectedId = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: .48),
      builder: (sheetContext) {
        var draftId = _selectedSortId;
        final maxSheetHeight = MediaQuery.sizeOf(sheetContext).height * .84;

        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: Container(
                constraints: BoxConstraints(maxHeight: maxSheetHeight),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(27),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.max,
                      children: [
                        Container(
                          width: 42,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFD4DEDC),
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: AppColors.mint.withValues(alpha: .65),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.tune_rounded,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'ترتيب الخدمات',
                                    style: TextStyle(
                                      color: AppColors.ink,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  SizedBox(height: 3),
                                  Text(
                                    'اختاري طريقة عرض النتائج',
                                    style: TextStyle(
                                      color: AppColors.muted,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        // The options scroll independently; actions stay visible.
                        Expanded(
                          child: ListView.separated(
                            padding: const EdgeInsets.only(bottom: 6),
                            itemCount: _sortOptions.length,
                            separatorBuilder: (_, __) =>
                            const SizedBox(height: 7),
                            itemBuilder: (context, index) {
                              final option = _sortOptions[index];
                              final active = draftId == option.id;

                              return Material(
                                color: active
                                    ? AppColors.mint.withValues(alpha: .30)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(15),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(15),
                                  onTap: () => setSheetState(
                                        () => draftId = option.id,
                                  ),
                                  child: Container(
                                    constraints: const BoxConstraints(
                                      minHeight: 58,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(15),
                                      border: Border.all(
                                        color: active
                                            ? AppColors.primary.withValues(
                                          alpha: .42,
                                        )
                                            : AppColors.line,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 36,
                                          height: 36,
                                          decoration: BoxDecoration(
                                            color: active
                                                ? AppColors.primary.withValues(
                                              alpha: .12,
                                            )
                                                : AppColors.background,
                                            borderRadius:
                                            BorderRadius.circular(11),
                                          ),
                                          child: Icon(
                                            option.icon,
                                            color: active
                                                ? AppColors.primary
                                                : AppColors.muted,
                                            size: 18,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                option.label,
                                                style: TextStyle(
                                                  color: AppColors.ink,
                                                  fontSize: 12,
                                                  fontWeight: active
                                                      ? FontWeight.w900
                                                      : FontWeight.w700,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                option.subtitle,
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
                                        Radio<String>(
                                          value: option.id,
                                          groupValue: draftId,
                                          activeColor: AppColors.primary,
                                          materialTapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                          visualDensity: VisualDensity.compact,
                                          onChanged: (value) {
                                            if (value != null) {
                                              setSheetState(
                                                    () => draftId = value,
                                              );
                                            }
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () =>
                                    Navigator.of(sheetContext).pop(),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size.fromHeight(44),
                                  foregroundColor: AppColors.ink,
                                  side: const BorderSide(
                                    color: AppColors.line,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: const Text('إلغاء'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: () => Navigator.of(sheetContext)
                                    .pop(draftId),
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size.fromHeight(44),
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.check_rounded,
                                  size: 17,
                                ),
                                label: const Text('تطبيق الترتيب'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (!mounted || selectedId == null) return;
    setState(() => _selectedSortId = selectedId);

    if (_isSectionPage) {
      // Home's featured/popular sections are already loaded, so sort locally
      // without making a redundant API request or mixing the two section lists.
      _searchServices(_searchController.text, controller);
    } else {
      await controller.fetchServices(
        query: _searchController.text,
        categoryId: widget.categoryId,
        categoryName: _effectiveCategoryName,
        sort: _selectedSort.sort,
        order: _selectedSort.order,
        fallbackIfEmpty: true,
      );
    }
  }

  double _numericValue(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is Map) {
      for (final key in ['average', 'avg', 'value', 'score', 'minutes', 'duration', 'price', 'amount']) {
        if (value[key] != null) {
          final result = _numericValue(value[key]);
          if (result != 0) return result;
        }
      }
    }
    final match = RegExp(r'-?\d+(?:[.,]\d+)?').firstMatch(value?.toString() ?? '');
    if (match == null) return 0;
    return double.tryParse(match.group(0)!.replaceAll(',', '.')) ?? 0;
  }

  List<ApiItem> _sortSectionItems(List<ApiItem> source) {
    final items = List<ApiItem>.from(source);
    final option = _selectedSort;
    if (option.sort == 'popular') return items;

    double getRating(ApiItem item) => _numericValue(
      item.raw['rating'] ?? item.raw['average_rating'] ?? item.raw['rating_average'] ?? item.raw['score'],
    );
    double getPrice(ApiItem item) => _numericValue(
      item.raw['price'] ?? item.raw['starting_price'] ?? item.raw['price_from'] ?? item.price,
    );
    double getDuration(ApiItem item) => _numericValue(
      item.raw['duration_minutes'] ?? item.raw['duration'] ?? item.raw['duration_label'] ?? item.subtitle,
    );

    switch (option.sort) {
      case 'rating':
        items.sort((a, b) => getRating(b).compareTo(getRating(a)));
        break;
      case 'price':
        items.sort((a, b) => getPrice(a).compareTo(getPrice(b)));
        break;
      case 'duration':
        items.sort((a, b) => getDuration(a).compareTo(getDuration(b)));
        break;
      case 'name':
        items.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        break;
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final controller = _catalogController;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF7FFFC),
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios),
            onPressed: () => Navigator.pop(context),
          ),
          backgroundColor: const Color(0xFFF7FFFC),
          foregroundColor: AppColors.ink,
          elevation: 0,
          title: Text(
            widget.doctors
                ? 'الأطباء والفريق الطبي'
                : (widget.screenTitle ?? widget.categoryName ?? 'الخدمات الطبية'),
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
          actions: [
            IconButton(
              tooltip: 'تحديث',
              onPressed: () => _reload(controller),
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        body: Obx(() {
          final loading = widget.doctors
              ? controller.loadingDoctors.value
              : controller.loadingServices.value;
          final items = widget.doctors
              ? controller.doctors
              : controller.services;
          final error = widget.doctors
              ? controller.doctorsError.value
              : controller.servicesError.value;

          if (loading && items.isEmpty) {
            return const LoadingState(
              label: 'جاري تحميل البيانات من الخادم...',
            );
          }

          return Column(
            children: [
              if (!widget.doctors)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          textDirection: TextDirection.rtl,
                          textInputAction: TextInputAction.search,
                          onSubmitted: (value) =>
                              _searchServices(value, controller),
                          decoration: InputDecoration(
                            hintText: 'ابحثي عن خدمة طبية...',
                            prefixIcon: const Icon(Icons.search_rounded),
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: const BorderSide(
                                color: AppColors.line,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: const BorderSide(
                                color: AppColors.line,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 9),
                      Material(
                        color: AppColors.mint,
                        borderRadius: BorderRadius.circular(15),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(15),
                          onTap: () => _showSortSheet(controller),
                          child: SizedBox(
                            width: 52,
                            height: 52,
                            child: Icon(
                              Icons.tune_rounded,
                              color: AppColors.primary,
                              size: 23,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              if (!widget.doctors)
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      'الترتيب الحالي: ${_selectedSort.label}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              if (!widget.doctors &&
                  !_isSectionPage &&
                  !_isAllServicesPage &&
                  (widget.categoryId != null || (widget.categoryName?.trim().isNotEmpty ?? false)))
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      'التصنيف: ${widget.categoryName ?? ''}',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: items.isEmpty
                    ? error.isNotEmpty
                    ? ErrorState(
                  message: error,
                  onRetry: () => _reload(controller),
                )
                    : const _EmptyCatalog()
                    : RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () => _reload(controller),
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: items.length,
                    separatorBuilder: (_, __) =>
                    const SizedBox(height: 9),
                    itemBuilder: (_, index) {
                      final item = items[index];
                      return MedicalCard(
                        item: item,
                        doctor: widget.doctors,
                        onTap: () {
                          if (widget.doctors) {
                            Get.to(
                                  () => StaffDetailsScreen(staff: item),
                              transition: Transition.rightToLeft,
                            );
                          } else {
                            Get.to(
                                  () => ServiceDetailsScreen(item: item),
                              transition: Transition.rightToLeft,
                            );
                          }
                        },
                      );
                    },
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _CatalogSortOption {
  const _CatalogSortOption({
    required this.id,
    required this.label,
    required this.subtitle,
    required this.sort,
    required this.icon,
    this.order,
  });

  final String id;
  final String label;
  final String subtitle;
  final String sort;
  final String? order;
  final IconData icon;
}

class _EmptyCatalog extends StatelessWidget {
  const _EmptyCatalog();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.search_off_rounded,
              size: 48,
              color: AppColors.muted,
            ),
            const SizedBox(height: 12),
            const Text(
              'لا توجد نتائج مطابقة',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'جرّبي كلمة بحث أخرى أو أعيدي تحميل القائمة.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}
