import 'package:get/get.dart';

import '../api/api_client.dart';
import '../api/api_settings.dart';
import '../models/api_item.dart';

class CatalogGetxController extends GetxController {
  final api = ApiClient.instance;
  final services = <ApiItem>[].obs;
  final doctors = <ApiItem>[].obs;
  final categories = <ApiItem>[].obs;
  final loadingServices = false.obs;
  final loadingDoctors = false.obs;
  final error = ''.obs;
  final servicesError = ''.obs;
  final doctorsError = ''.obs;
  final categoriesError = ''.obs;

  int _servicesRequestId = 0;
  int _doctorsRequestId = 0;

  // The API data is public and shared by the catalog pages. Caching it avoids
  // refetching the same list when the user opens "عرض الكل" from another home
  // section, while each visible CatalogScreen has its own controller/state.
  static final Map<String, List<ApiItem>> _serviceCache = {};
  static final Map<String, List<ApiItem>> _doctorCache = {};
  static List<ApiItem>? _categoriesCache;

  String _serviceKey({
    String? query,
    String? categoryId,
    String? categoryName,
    String? sort,
    String? order,
  }) {
    return 'q=${(query ?? '').trim().toLowerCase()}'
        '|category=${(categoryId ?? '').trim()}'
        '|categoryName=${(categoryName ?? '').trim().toLowerCase()}'
        '|sort=${(sort ?? '').trim().toLowerCase()}'
        '|order=${(order ?? '').trim().toLowerCase()}';
  }

  @override
  void onInit() {
    super.onInit();
    // Do not launch services, doctors, and categories together here. The
    // screen that needs a list requests only that list, avoiding duplicate
    // startup requests from MainScreen's IndexedStack.
  }

  dynamic _unwrap(dynamic value) {
    var current = value;
    for (var i = 0; i < 6; i++) {
      if (current is Map) {
        dynamic next;
        for (final key in [
          'data',
          'items',
          'results',
          'services',
          'staff',
          'categories',
          'reviews',
        ]) {
          if (current[key] != null) {
            next = current[key];
            break;
          }
        }
        if (next == null) break;
        current = next;
      } else {
        break;
      }
    }
    return current;
  }

  List<ApiItem> _parse(dynamic value) {
    final list = _unwrap(value);
    if (list is! List) return <ApiItem>[];

    return list
        .whereType<Map>()
        .map((item) => ApiItem.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<void> fetchServices({
    String? query,
    String? categoryId,
    String? categoryName,
    bool force = false,
    bool fallbackIfEmpty = true,
    String? sort,
    String? order,
  }) async {
    final cleanQuery = (query ?? '').trim();
    final cleanCategory = (categoryId ?? '').trim();
    final requestedCategoryName = (categoryName ?? '').trim();
    final cleanCategoryName = const {
      'كل الخدمات',
      'جميع الخدمات',
      'جميع الخدمات الطبية',
    }.contains(requestedCategoryName)
        ? ''
        : requestedCategoryName;
    final hasCategoryFilter =
        cleanCategory.isNotEmpty || cleanCategoryName.isNotEmpty;
    final cleanSort = (sort ?? '').trim().toLowerCase();
    final cleanOrder = (order ?? '').trim().toLowerCase();
    final key = _serviceKey(
      query: cleanQuery,
      categoryId: cleanCategory,
      categoryName: cleanCategoryName,
      sort: cleanSort,
      order: cleanOrder,
    );

    if (!force && _serviceCache.containsKey(key)) {
      services.assignAll(_serviceCache[key]!);
      servicesError.value = '';
      error.value = '';
      loadingServices.value = false;
      return;
    }

    // If the Home tab has already loaded the unfiltered service page, show a
    // category-filtered cached result immediately instead of leaving the user
    // staring at a spinner. A server request is only needed if the cache has
    // no matching services at all.
    if (!force && cleanQuery.isEmpty && hasCategoryFilter) {
      final allCached = _serviceCache[_serviceKey()];
      if (allCached != null && allCached.isNotEmpty) {
        var cachedMatches = allCached
            .where((item) => _belongsToCategory(
          item.raw,
          cleanCategory,
          categoryName: cleanCategoryName,
        ))
            .toList();
        if (cleanSort.isNotEmpty && cleanSort != 'popular') {
          cachedMatches = _sortServicesLocally(cachedMatches, cleanSort, cleanOrder);
        }
        if (cachedMatches.isNotEmpty) {
          services.assignAll(cachedMatches);
          _serviceCache[key] = List<ApiItem>.unmodifiable(cachedMatches);
          servicesError.value = '';
          error.value = '';
          loadingServices.value = false;
          return;
        }
      }
    }

    final requestId = ++_servicesRequestId;
    loadingServices.value = true;
    error.value = '';
    servicesError.value = '';

    // Don't briefly show a previous category's services under a new title.
    services.clear();

    try {
      final params = <String, String>{
        'page': '1',
        'per_page': '30',
      };
      if (cleanQuery.isNotEmpty) params['q'] = cleanQuery;
      if (cleanCategory.isNotEmpty) params['category_id'] = cleanCategory;
      if (cleanSort.isNotEmpty) params['sort'] = cleanSort;
      if (cleanOrder.isNotEmpty) params['order'] = cleanOrder;

      final response = await api.get(
        ApiSettings.services,
        query: params,
        authenticated: false,
      );

      var parsed = _parse(response['data']);

      // Cache an unfiltered list before applying any local category matching.
      // It can be reused by category screens that need a local fallback.
      if (cleanQuery.isEmpty && !hasCategoryFilter && parsed.isNotEmpty) {
        _serviceCache[key] = List<ApiItem>.unmodifiable(parsed);
        // Keep the unfiltered/default list separately for category fallbacks.
        if (cleanSort.isEmpty && cleanOrder.isEmpty) {
          _serviceCache[_serviceKey()] = List<ApiItem>.unmodifiable(parsed);
        }
      }

      // If there is no usable category ID, filter the all-services response
      // locally by the category relationship/name. When a category ID is
      // supplied, trust the documented API filter if it returns records; only
      // use local matching as a fallback when that filtered response is empty.
      if (parsed.isNotEmpty &&
          cleanQuery.isEmpty &&
          cleanCategory.isEmpty &&
          cleanCategoryName.isNotEmpty) {
        final allItems = parsed;
        _serviceCache[_serviceKey(sort: cleanSort, order: cleanOrder)] =
        List<ApiItem>.unmodifiable(allItems);
        parsed = allItems
            .where((item) => _belongsToCategory(
          item.raw,
          cleanCategory,
          categoryName: cleanCategoryName,
        ))
            .toList();
      } else if (parsed.isNotEmpty &&
          cleanQuery.isEmpty &&
          cleanCategory.isNotEmpty &&
          parsed.any((item) => _hasCategoryMetadata(item.raw))) {
        // If the response contains explicit category relations, drop unrelated
        // records when at least one matching record can be identified locally.
        // If no record matches, trust the documented server-side category
        // filter rather than incorrectly blanking the screen.
        final matching = parsed
            .where((item) => _belongsToCategory(
          item.raw,
          cleanCategory,
          categoryName: cleanCategoryName,
        ))
            .toList();
        if (matching.isNotEmpty) parsed = matching;
      }

      // Some server responses can return an empty filtered list even while
      // the catalogue contains services linked to that category. Fall back to
      // the cached/all-services response only for category results that are
      // expected to contain services.
      if (parsed.isEmpty &&
          fallbackIfEmpty &&
          cleanQuery.isEmpty &&
          hasCategoryFilter) {
        var allItems = _serviceCache[_serviceKey()];
        var locallyMatched = allItems == null
            ? <ApiItem>[]
            : allItems
            .where((item) => _belongsToCategory(
          item.raw,
          cleanCategory,
          categoryName: cleanCategoryName,
        ))
            .toList();

        // If the cache is incomplete or the API filter missed its records,
        // retry against a larger unfiltered page. This path is only used when
        // a category query returned no data, not on normal startup.
        if (locallyMatched.isEmpty) {
          try {
            final allResponse = await api.get(
              ApiSettings.services,
              query: const {'page': '1', 'per_page': '100'},
              authenticated: false,
            );
            final freshItems = _parse(allResponse['data']);
            if (freshItems.isNotEmpty) {
              allItems = freshItems;
              _serviceCache[_serviceKey()] =
              List<ApiItem>.unmodifiable(freshItems);
              locallyMatched = freshItems
                  .where((item) => _belongsToCategory(
                item.raw,
                cleanCategory,
                categoryName: cleanCategoryName,
              ))
                  .toList();
            }
          } catch (_) {
            // Preserve the successful empty filtered result; the screen shows
            // its friendly empty state instead of turning this into an error.
          }
        }

        if (locallyMatched.isNotEmpty) parsed = locallyMatched;
      }

      if (cleanSort.isNotEmpty && cleanSort != 'popular') {
        parsed = _sortServicesLocally(parsed, cleanSort, cleanOrder);
      }

      if (requestId == _servicesRequestId) {
        services.assignAll(parsed);
        if (parsed.isNotEmpty) {
          _serviceCache[key] = List<ApiItem>.unmodifiable(parsed);
        } else {
          _serviceCache.remove(key);
        }
      }
    } catch (e) {
      if (requestId == _servicesRequestId) {
        servicesError.value =
            e.toString().replaceFirst('Exception: ', '').trim();
        error.value = servicesError.value;
      }
    } finally {
      if (requestId == _servicesRequestId) {
        loadingServices.value = false;
      }
    }
  }

  List<ApiItem> _sortServicesLocally(
      List<ApiItem> source,
      String sort,
      String order,
      ) {
    final items = List<ApiItem>.from(source);
    final ascending = order != 'desc';

    double numberFrom(dynamic value) {
      if (value is num) return value.toDouble();
      if (value is Map) {
        for (final key in [
          'average', 'avg', 'value', 'score', 'minutes', 'duration',
          'amount', 'price', 'rating', 'stars',
        ]) {
          if (value[key] != null) {
            final parsed = numberFrom(value[key]);
            if (parsed != 0) return parsed;
          }
        }
      }
      final text = value?.toString() ?? '';
      final match = RegExp(r'-?\d+(?:[.,]\d+)?').firstMatch(text);
      if (match == null) return 0;
      return double.tryParse(match.group(0)!.replaceAll(',', '.')) ?? 0;
    }

    double rating(ApiItem item) => numberFrom(
      item.raw['rating'] ??
          item.raw['average_rating'] ??
          item.raw['rating_average'] ??
          item.raw['reviews_average'] ??
          item.raw['score'],
    );

    double price(ApiItem item) => numberFrom(
      item.raw['price'] ??
          item.raw['starting_price'] ??
          item.raw['price_from'] ??
          item.raw['formatted_price'] ??
          item.price,
    );

    double duration(ApiItem item) => numberFrom(
      item.raw['duration_minutes'] ??
          item.raw['duration'] ??
          item.raw['duration_label'] ??
          item.raw['minutes'] ??
          item.subtitle,
    );

    int compare(double a, double b) => ascending ? a.compareTo(b) : b.compareTo(a);

    switch (sort) {
      case 'rating':
        items.sort((a, b) => compare(rating(a), rating(b)));
        break;
      case 'price':
        items.sort((a, b) => compare(price(a), price(b)));
        break;
      case 'duration':
        items.sort((a, b) => compare(duration(a), duration(b)));
        break;
      case 'name':
        items.sort((a, b) => ascending
            ? a.name.toLowerCase().compareTo(b.name.toLowerCase())
            : b.name.toLowerCase().compareTo(a.name.toLowerCase()));
        break;
    // Popularity order is supplied by the documented API; do not fabricate
    // a local popularity metric if the response does not include one.
    }

    return items;
  }

  bool _hasCategoryMetadata(Map<String, dynamic> raw) {
    const directKeys = [
      'category_id', 'categoryId', 'service_category_id', 'category_name',
      'categoryName', 'service_category_name', 'category_title', 'category_label',
      'category', 'categories', 'category_ids', 'categories_ids', 'service_categories',
    ];
    if (directKeys.any((key) => raw[key] != null)) return true;
    final service = raw['service'];
    if (service is Map && directKeys.any((key) => service[key] != null)) return true;
    return false;
  }

  bool _belongsToCategory(
      Map<String, dynamic> raw,
      String categoryId, {
        String categoryName = '',
      }) {
    final targetId = categoryId.trim();
    final targetName = categoryName.trim().toLowerCase();

    bool sameId(dynamic value) => targetId.isNotEmpty &&
        value != null && value.toString().trim() == targetId;

    bool sameName(dynamic value) => targetName.isNotEmpty &&
        value != null && value.toString().trim().toLowerCase() == targetName;

    bool inspectCategory(dynamic value) {
      if (value is List) return value.any(inspectCategory);
      if (value is! Map) return sameId(value) || sameName(value);

      for (final key in [
        'id', 'category_id', 'categoryId', 'service_category_id', 'uuid', 'slug',
      ]) {
        if (sameId(value[key])) return true;
      }
      for (final key in [
        'name', 'name_ar', 'category_name', 'categoryName', 'title', 'title_ar',
        'label', 'display_name', 'category_title', 'service_category_name',
      ]) {
        if (sameName(value[key])) return true;
      }
      return false;
    }

    const idKeys = ['category_id', 'categoryId', 'service_category_id'];
    const nameKeys = [
      'category_name', 'categoryName', 'service_category_name',
      'category_title', 'category_label',
    ];

    for (final key in idKeys) {
      if (sameId(raw[key])) return true;
    }
    for (final key in nameKeys) {
      if (sameName(raw[key])) return true;
    }
    for (final key in [
      'category_ids', 'categories_ids', 'category', 'categories',
      'service_categories', 'category_relations',
    ]) {
      if (inspectCategory(raw[key])) return true;
    }

    final service = raw['service'];
    if (service is Map) {
      for (final key in idKeys) {
        if (sameId(service[key])) return true;
      }
      for (final key in nameKeys) {
        if (sameName(service[key])) return true;
      }
      for (final key in [
        'category_ids', 'categories_ids', 'category', 'categories',
        'service_categories', 'category_relations',
      ]) {
        if (inspectCategory(service[key])) return true;
      }
    }

    return false;
  }

  Future<void> fetchDoctors({Object? serviceId, bool force = false}) async {
    final cleanServiceId = serviceId?.toString().trim() ?? '';
    final key = 'service=$cleanServiceId';

    if (!force && _doctorCache.containsKey(key)) {
      doctors.assignAll(_doctorCache[key]!);
      doctorsError.value = '';
      loadingDoctors.value = false;
      return;
    }

    final requestId = ++_doctorsRequestId;
    loadingDoctors.value = true;
    doctorsError.value = '';
    doctors.clear();

    try {
      final query = <String, String>{};
      if (cleanServiceId.isNotEmpty) query['service_id'] = cleanServiceId;

      final response = await api.get(
        ApiSettings.staff,
        query: query,
        authenticated: false,
      );

      if (requestId == _doctorsRequestId) {
        final parsed = _parse(response['data']);
        doctors.assignAll(parsed);
        if (parsed.isNotEmpty) {
          _doctorCache[key] = List<ApiItem>.unmodifiable(parsed);
        } else {
          _doctorCache.remove(key);
        }
      }
    } catch (e) {
      if (requestId == _doctorsRequestId) {
        doctorsError.value =
            e.toString().replaceFirst('Exception: ', '').trim();
        if (services.isEmpty) error.value = doctorsError.value;
      }
    } finally {
      if (requestId == _doctorsRequestId) loadingDoctors.value = false;
    }
  }

  Future<void> fetchCategories({bool force = false}) async {
    if (!force && _categoriesCache != null) {
      categories.assignAll(_categoriesCache!);
      categoriesError.value = '';
      return;
    }

    categoriesError.value = '';
    try {
      final response = await api.get(
        ApiSettings.categories,
        authenticated: false,
      );
      final parsed = _parse(response['data']);
      categories.assignAll(parsed);
      if (parsed.isNotEmpty) {
        _categoriesCache = List<ApiItem>.unmodifiable(parsed);
      } else {
        _categoriesCache = null;
      }
    } catch (e) {
      categoriesError.value =
          e.toString().replaceFirst('Exception: ', '').trim();
      if (error.isEmpty) error.value = categoriesError.value;
    }
  }
}
