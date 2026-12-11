import 'package:dio/dio.dart';
import '../../../core/error/app_exception.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/storage/secure_storage_service.dart';
import '../domain/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._client, this._storage);
  final DioClient _client;
  final SecureStorageService _storage;
  static const _apiKey = String.fromEnvironment('REQRES_API_KEY');

  Options get _options => Options(headers: {
        if (_apiKey.isNotEmpty) 'x-api-key': _apiKey,
      });

  Future<void> _authenticate(String endpoint, String email, String password) async {
    if (_apiKey.isEmpty) {
      throw const AppException(
        'Не задано ReqRes API key. Запустіть застосунок з --dart-define=REQRES_API_KEY=ВАШ_КЛЮЧ.',
      );
    }
    try {
      final response = await _client.auth.post<Map<String, dynamic>>(
        endpoint,
        data: {'email': email.trim(), 'password': password},
        options: _options,
      );
      final token = response.data?['token'] as String?;
      if (token == null || token.isEmpty) {
        throw const AppException('API не повернув токен авторизації.');
      }
      await _storage.saveSession(token: token, email: email.trim());
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? (error.response?.data['error']?.toString() ?? 'Помилка авторизації')
          : 'Не вдалося зв’язатися з ReqRes.';
      throw AppException(message);
    }
  }

  @override
  Future<void> login(String email, String password) =>
      _authenticate(ApiEndpoints.login, email, password);

  @override
  Future<void> register(String email, String password) =>
      _authenticate(ApiEndpoints.register, email, password);

  @override
  Future<void> logout() => _storage.clearSession();

  @override
  Future<bool> hasSession() async => (await _storage.readToken())?.isNotEmpty ?? false;

  @override
  Future<String?> currentEmail() => _storage.readEmail();
}
