import 'dart:async';

import 'package:get/get.dart';

import '../api/api_client.dart';
import '../api/api_settings.dart';
import '../models/api_item.dart';

class HomeGetxController extends GetxController {
  final api = ApiClient.instance;

  final isLoading = false.obs;
  final error = ''.obs;
  final place = <String, dynamic>{}.obs;
  final homeData = <String, dynamic>{}.obs;
  final banners = <ApiItem>[].obs;
  final categories = <ApiItem>[].obs;
  final featured = <ApiItem>[].obs;
  final popular = <ApiItem>[].obs;
  final staff = <ApiItem>[].obs;
  final reviews = <ApiItem>[].obs;
  final queue = Rxn<Map<String, dynamic>>();

  int _homeRequestId = 0;

  @override
  void onInit() {
    super.onInit();
    fetchHome();
  }

  /// Load the home feed and place details concurrently.
  ///
  /// The home feed is the critical request. The page becomes usable as soon
  /// as it arrives; the separate place metadata request must not keep the
  /// entire home screen in a loading state.
  Future<void> fetchHome() async {
    final requestId = ++_homeRequestId;
    isLoading.value = true;
    error.value = '';

    unawaited(_fetchPlaceInfo());

    try {
      final response = await api.get(
        ApiSettings.home,
        authenticated: false,
      );

      if (requestId != _homeRequestId) return;

      final data = _payload(response['data']);
      homeData.assignAll(data);
      final embeddedPlace = data['place'];
      if (embeddedPlace is Map && place.isEmpty) {
        place.assignAll(Map<String, dynamic>.from(embeddedPlace));
      }
      banners.assignAll(_items(data['banners']));
      categories.assignAll(_items(data['categories']));
      featured.assignAll(_items(data['featured']));
      popular.assignAll(_items(data['popular']));
      staff.assignAll(_items(data['staff']));
      reviews.assignAll(_items(data['latest_reviews'] ?? data['reviews']));

      final q = data['queue'];
      queue.value = q is Map ? Map<String, dynamic>.from(q) : null;
    } catch (e) {
      if (requestId == _homeRequestId) {
        error.value = _message(e);
      }
    } finally {
      if (requestId == _homeRequestId) {
        isLoading.value = false;
      }
    }
  }

  Future<void> _fetchPlaceInfo() async {
    try {
      final response = await api.get(
        ApiSettings.placeInfo,
        authenticated: false,
      );
      place.assignAll(_payload(response['data']));
    } catch (_) {
      // Place metadata is secondary; never turn a successful home feed into
      // an error screen just because this supplementary request failed.
      // The screen already has safe fallbacks for missing metadata.
    }
  }

  Map<String, dynamic> _payload(dynamic value) {
    if (value is! Map) return <String, dynamic>{};

    var result = Map<String, dynamic>.from(value);
    for (var i = 0; i < 4; i++) {
      final nested = result['data'];
      final isEnvelope = result.keys.every(
        (key) => const {
          'data',
          'meta',
          'message',
          'success',
          'status',
        }.contains('$key'),
      );
      if (nested is Map && isEnvelope) {
        result = Map<String, dynamic>.from(nested);
      } else {
        break;
      }
    }
    return result;
  }

  List<ApiItem> _items(dynamic value) {
    var current = value;

    // Support both a direct list and common paginated/resource wrappers.
    for (var i = 0; i < 5; i++) {
      if (current is List) break;
      if (current is! Map) return <ApiItem>[];

      dynamic next;
      for (final key in [
        'data',
        'items',
        'results',
        'services',
        'categories',
        'staff',
        'reviews',
        'banners',
      ]) {
        if (current[key] != null) {
          next = current[key];
          break;
        }
      }

      if (next == null || identical(next, current)) {
        return <ApiItem>[];
      }
      current = next;
    }

    if (current is! List) return <ApiItem>[];

    return current
        .whereType<Map>()
        .map((item) => ApiItem.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  String _message(Object error) =>
      error.toString().replaceFirst('Exception: ', '').trim();
}
