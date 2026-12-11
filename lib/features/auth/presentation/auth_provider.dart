import 'package:flutter/foundation.dart';
import '../../../core/error/app_exception.dart';
import '../domain/auth_repository.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repository);
  final AuthRepository _repository;
  bool isLoading = true;
  bool isAuthenticated = false;
  String? email;
  String? error;

  Future<void> initialize() async {
    isAuthenticated = await _repository.hasSession();
    email = await _repository.currentEmail();
    isLoading = false;
    notifyListeners();
  }

  Future<bool> login(String value, String password, {bool register = false}) async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      if (register) {
        await _repository.register(value, password);
      } else {
        await _repository.login(value, password);
      }
      isAuthenticated = true;
      email = value.trim();
      return true;
    } on AppException catch (e) {
      error = e.message;
      return false;
    } catch (_) {
      error = 'Сталася неочікувана помилка.';
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _repository.logout();
    isAuthenticated = false;
    email = null;
    notifyListeners();
  }
}
