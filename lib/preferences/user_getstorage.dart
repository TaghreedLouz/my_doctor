import 'package:get_storage/get_storage.dart';
import '../models/customer.dart';

class UserGetStorage {
  UserGetStorage._();
  static final UserGetStorage _instance = UserGetStorage._();
  factory UserGetStorage() => _instance;
  final GetStorage box = GetStorage();

  String getToken() => '${box.read('token') ?? ''}';
  bool get isLoggedIn => getToken().isNotEmpty;
  Customer? getUser() {
    final value = box.read('user');
    if (value is Map) return Customer.fromJson(Map<String, dynamic>.from(value));
    return null;
  }
  Future<void> save(Customer user, String token) async {
    await box.write('token', token);
    await box.write('user', user.toJson());
  }
  Future<void> logout() async {
    await box.remove('token');
    await box.remove('user');
  }
}
