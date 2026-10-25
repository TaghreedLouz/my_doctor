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

  @override
  void onInit() {
    super.onInit();
    fetchHome();
  }

  Future<void> fetchHome() async {
    isLoading.value = true;
    error.value = '';
    var homeLoaded = false;
    try {
      final response = await api.get(ApiSettings.home, authenticated: false);
      final data = _payload(response['data']);
      homeData.assignAll(data);
      banners.assignAll(_items(data['banners']));
      categories.assignAll(_items(data['categories']));
      featured.assignAll(_items(data['featured']));
      popular.assignAll(_items(data['popular']));
      staff.assignAll(_items(data['staff']));
      reviews.assignAll(_items(data['latest_reviews'] ?? data['reviews']));
      final q = data['queue'];
      queue.value = q is Map ? Map<String, dynamic>.from(q) : null;
      homeLoaded = true;
    } catch (e) {
      error.value = _message(e);
    }

    // This endpoint is useful metadata, but it must not block the home feed.
    try {
      final response = await api.get(ApiSettings.placeInfo, authenticated: false);
      place.assignAll(_payload(response['data']));
    } catch (e) {
      if (!homeLoaded && error.isEmpty) error.value = _message(e);
    } finally {
      isLoading.value = false;
    }
  }

  Map<String, dynamic> _payload(dynamic value) {
    if (value is! Map) return <String, dynamic>{};
    var result = Map<String, dynamic>.from(value);
    // Some API resources wrap their payload one additional time.
    for (var i = 0; i < 2; i++) {
      final nested = result['data'];
      if (nested is Map && result.keys.every((k) => k == 'data' || k == 'meta')) {
        result = Map<String, dynamic>.from(nested);
      } else {
        break;
      }
    }
    return result;
  }

  List<ApiItem> _items(dynamic value) {
    if (value is Map) {
      value = value['data'] ?? value['items'] ?? value['results'];
    }
    if (value is! List) return <ApiItem>[];
    return value
        .whereType<Map>()
        .map((item) => ApiItem.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  String _message(Object error) =>
      error.toString().replaceFirst('Exception: ', '').trim();
}
