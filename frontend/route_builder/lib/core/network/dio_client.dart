import 'package:dio/dio.dart';

import '../constants/app_constants.dart';
import 'api_config.dart';
import 'retry_interceptor.dart';

/// The single, centrally configured Dio instance (Constitution VI).
Dio createDioClient({String baseUrl = ApiConfig.baseUrl, Sleep? sleep}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: AppConstants.connectTimeout,
      receiveTimeout: AppConstants.receiveTimeout,
      headers: <String, Object>{'Accept': 'application/json'},
      responseType: ResponseType.plain,
    ),
  );
  dio.interceptors.add(RetryInterceptor(dio: dio, sleep: sleep));
  return dio;
}
