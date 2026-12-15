import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../services/storage_service.dart';
import 'api_constants.dart';

class ApiException implements Exception {
  ApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

class DioClient {
  DioClient(StorageService storage) {
    _dio = Dio(BaseOptions(
      baseUrl: ApiConstants.baseUrl,
      connectTimeout: ApiConstants.timeout,
      sendTimeout: kIsWeb ? null : ApiConstants.timeout,
      receiveTimeout: ApiConstants.timeout,
      contentType: Headers.jsonContentType,
      headers: {
        'Accept': 'application/json',
        'X-API-KEY': ApiConstants.apiKey,
      },
    ));
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        final token = storage.token;
        if (token != null) options.headers['Authorization'] = 'Bearer $token';
        handler.next(options);
      },
      onError: (e, handler) {
        final hadToken = e.requestOptions.headers.containsKey('Authorization');
        if (e.response?.statusCode == 401 && hadToken) onUnauthorized?.call();
        handler.next(e);
      },
    ));
  }

  late final Dio _dio;
  VoidCallback? onUnauthorized;

  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) =>
      _send(() => _dio.post(path, data: body));

  Future<Map<String, dynamic>> get(String path) => _send(() => _dio.get(path));

  Future<Map<String, dynamic>> _send(Future<Response> Function() call) async {
    try {
      var data = (await call()).data;
      if (data is String) data = jsonDecode(data);
      // countries/list returns a bare array.
      if (data is List) return {'data': data};
      final json = _decode(data);
      if (json == null) throw ApiException('Unexpected response from server.');
      final code = json['statuscode'];
      if (code != null && '$code' != '200') {
        throw ApiException('${json['message'] ?? 'Request failed.'}');
      }
      return json;
    } on DioException catch (e) {
      throw ApiException(_message(e));
    } on FormatException {
      throw ApiException('Unexpected response from server.');
    }
  }

    Future<Map<String, dynamic>> upload(String path, FormData form) =>
      _send(() => _dio.post(path,
          data: form, options: Options(contentType: 'multipart/form-data')));

  Future<Uint8List> bytes(String path) async {
    try {
      final res = await _dio.get<List<int>>(path,
          options: Options(responseType: ResponseType.bytes));
      return Uint8List.fromList(res.data ?? []);
    } on DioException catch (e) {
      throw ApiException(_message(e));
    }
  }

    Future<Map<String, dynamic>> postForCompany(
          String path, int companyId, Map<String, dynamic> body) =>
      _send(() => _dio.post(path,
          data: body,
          options: Options(headers: {'X-Property-Company-Id': '$companyId'})));

      Future<Map<String, dynamic>> finance(String path, String companyId,
      [Map<String, dynamic>? body]) {
    final options = Options(headers: {'X-Financial-Company-Id': companyId});
    return _send(() => body == null
        ? _dio.get(path, options: options)
        : _dio.post(path, data: body, options: options));
  }

  Map<String, dynamic>? _decode(dynamic data) {
    try {
      if (data is String) data = jsonDecode(data);
      return data is Map ? Map<String, dynamic>.from(data) : null;
    } on FormatException {
      return null;
    }
  }

  String _message(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'The server took too long to respond. Try again.';
      case DioExceptionType.connectionError:
        return kIsWeb
            ? 'Cannot reach the server. On web this is usually CORS.'
            : 'Cannot reach the server. Check your internet connection.';
      case DioExceptionType.badCertificate:
        return 'Secure connection failed.';
      case DioExceptionType.cancel:
        return 'Request cancelled.';
      default:
        final server = _decode(e.response?.data)?['message'];
        if (server != null) return '$server';
        if ((e.response?.statusCode ?? 0) >= 500) {
          return 'Server error. Try again shortly.';
        }
        return 'Something went wrong. Try again.';
    }
  }
}