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

  @override
  void onInit() {
    super.onInit();
    fetchServices();
    fetchDoctors();
    fetchCategories();
  }

  dynamic _unwrap(dynamic value) {
    var current = value;
    for (var i = 0; i < 3; i++) {
      if (current is Map) {
        current = current['data'] ?? current['items'] ?? current['results'] ?? current['services'] ?? current['staff'];
      } else {
        break;
      }
    }
    return current;
  }

  List<ApiItem> _parse(dynamic value) {
    final list = _unwrap(value);
    if (list is! List) return <ApiItem>[];
    return list.whereType<Map>()
        .map((e) => ApiItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> fetchServices({String? query, String? categoryId}) async {
    final requestId = ++_servicesRequestId;
    loadingServices.value = true;
    error.value = '';
    servicesError.value = '';
    try {
      final params = <String, String>{'page': '1', 'per_page': '30'};
      if (query != null && query.trim().isNotEmpty) params['q'] = query.trim();
      if (categoryId != null && categoryId.isNotEmpty) params['category_id'] = categoryId;
      final response = await api.get(ApiSettings.services, query: params, authenticated: false);
      if (requestId == _servicesRequestId) services.assignAll(_parse(response['data']));
    } catch (e) {
      if (requestId == _servicesRequestId) { servicesError.value = e.toString().replaceFirst('Exception: ', ''); error.value = servicesError.value; }
    } finally {
      if (requestId == _servicesRequestId) loadingServices.value = false;
    }
  }

  Future<void> fetchDoctors({Object? serviceId}) async {
    final requestId = ++_doctorsRequestId;
    loadingDoctors.value = true;
    doctorsError.value = '';
    try {
      final query = <String, String>{};
      if (serviceId != null && '$serviceId'.trim().isNotEmpty) {
        query['service_id'] = '$serviceId';
        // Do not show doctors from a previous service while this filtered request runs.
        doctors.clear();
      }
      final response = await api.get(
        ApiSettings.staff,
        query: query,
        authenticated: false,
      );
      if (requestId == _doctorsRequestId) {
        doctors.assignAll(_parse(response['data']));
      }
    } catch (e) {
      if (requestId == _doctorsRequestId) { doctorsError.value = e.toString().replaceFirst('Exception: ', ''); if (services.isEmpty) error.value = doctorsError.value; }
    } finally {
      if (requestId == _doctorsRequestId) loadingDoctors.value = false;
    }
  }

  Future<void> fetchCategories() async {
    categoriesError.value = '';
    try {
      final response = await api.get(ApiSettings.categories, authenticated: false);
      categories.assignAll(_parse(response['data']));
    } catch (e) {
      categoriesError.value = e.toString().replaceFirst('Exception: ', '');
      if (error.isEmpty) error.value = categoriesError.value;
    }
  }
}
