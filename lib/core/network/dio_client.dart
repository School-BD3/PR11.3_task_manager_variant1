import 'package:dio/dio.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';
import '../storage/secure_storage_service.dart';
import 'api_endpoints.dart';
import 'interceptors/auth_interceptor.dart';
import 'interceptors/retry_interceptor.dart';

class DioClient {
  DioClient(SecureStorageService storage)
      : auth = Dio(BaseOptions(
          baseUrl: ApiEndpoints.reqresBaseUrl,
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 15),
          headers: {'Content-Type': 'application/json'},
        )),
        tasks = Dio(BaseOptions(
          baseUrl: ApiEndpoints.jsonPlaceholderBaseUrl,
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 15),
          headers: {'Content-Type': 'application/json'},
        )) {
    auth.interceptors.addAll([
      AuthInterceptor(storage),
      PrettyDioLogger(requestHeader: false, requestBody: true, responseBody: false),
    ]);
    tasks.interceptors.addAll([
      AuthInterceptor(storage),
      PrettyDioLogger(requestHeader: false, requestBody: true, responseBody: false),
      RetryInterceptor(tasks),
    ]);
  }

  final Dio auth;
  final Dio tasks;
}
