import 'dart:async';
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import '../core/storage/storage_service.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  ApiException(this.message, [this.statusCode]);

  @override
  String toString() => message;
}

class ApiService {
  final StorageService storage;
  late final Dio _dio;
  bool _isRefreshing = false;
  final List<Completer<String?>> _refreshWaiters = [];

  ApiService(this.storage) {
    _dio = Dio(
      BaseOptions(
        baseUrl: storage.getApiBaseUrl(),
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 20),
        headers: {'Accept': 'application/json'},
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          options.baseUrl = storage.getApiBaseUrl();
          final token = await storage.getAccessToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final status = error.response?.statusCode;
          final requestPath = error.requestOptions.path;
          final alreadyRetried = error.requestOptions.extra['_retried'] == true;

          if (status == 401 &&
              !alreadyRetried &&
              !requestPath.contains('/auth/login') &&
              !requestPath.contains('/auth/refresh')) {
            final newToken = await _attemptRefresh();
            if (newToken != null) {
              final opts = error.requestOptions;
              opts.extra['_retried'] = true;
              opts.headers['Authorization'] = 'Bearer $newToken';
              try {
                final response = await _dio.fetch(opts);
                return handler.resolve(response);
              } catch (e) {
                return handler.next(error);
              }
            }
          }
          handler.next(error);
        },
      ),
    );
  }

  String get baseUrl => storage.getApiBaseUrl();

  Future<String?> _attemptRefresh() async {
    if (_isRefreshing) {
      final completer = Completer<String?>();
      _refreshWaiters.add(completer);
      return completer.future;
    }

    _isRefreshing = true;
    try {
      final refreshToken = await storage.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        _resolveWaiters(null);
        return null;
      }

      final refreshDio = Dio(BaseOptions(baseUrl: storage.getApiBaseUrl()));
      final res = await refreshDio.post('/auth/refresh', data: {'refreshToken': refreshToken});
      final data = res.data['data'] as Map<String, dynamic>?;
      final newAccess = data?['accessToken']?.toString();
      final newRefresh = data?['refreshToken']?.toString();

      if (newAccess != null && newRefresh != null) {
        await storage.saveTokens(newAccess, newRefresh);
        _resolveWaiters(newAccess);
        return newAccess;
      }
      await storage.clearTokens();
      _resolveWaiters(null);
      return null;
    } catch (_) {
      await storage.clearTokens();
      _resolveWaiters(null);
      return null;
    } finally {
      _isRefreshing = false;
    }
  }

  void _resolveWaiters(String? token) {
    for (final c in _refreshWaiters) {
      if (!c.isCompleted) c.complete(token);
    }
    _refreshWaiters.clear();
  }

  dynamic _extractResponse(Response res) {
    final body = res.data;
    if (body is Map<String, dynamic>) {
      if (body['success'] == false) {
        throw ApiException(body['message']?.toString() ?? 'Request failed', res.statusCode);
      }
      return body;
    }
    return body;
  }

  Never _handleDioError(DioException e) {
    final data = e.response?.data;
    if (data is Map<String, dynamic> && data['message'] != null) {
      throw ApiException(data['message'].toString(), e.response?.statusCode);
    }
    if (e.type == DioExceptionType.connectionTimeout || e.type == DioExceptionType.connectionError) {
      throw ApiException(
        'Cannot connect to DEMO CINAX server at $baseUrl. Please verify the backend is running.',
        e.response?.statusCode,
      );
    }
    throw ApiException(e.message ?? 'Network error occurred.', e.response?.statusCode);
  }

  Future<Map<String, dynamic>> get(String path, {Map<String, dynamic>? query}) async {
    try {
      final res = await _dio.get(path, queryParameters: query);
      return Map<String, dynamic>.from(_extractResponse(res) as Map);
    } on DioException catch (e) {
      _handleDioError(e);
    }
  }

  Future<String> getRawText(String path, {Map<String, dynamic>? query}) async {
    try {
      final res = await _dio.get<String>(
        path,
        queryParameters: query,
        options: Options(responseType: ResponseType.plain),
      );
      return res.data ?? '';
    } on DioException catch (e) {
      _handleDioError(e);
    }
  }

  Future<Map<String, dynamic>> post(String path, {dynamic data}) async {
    try {
      final res = await _dio.post(path, data: data);
      return Map<String, dynamic>.from(_extractResponse(res) as Map);
    } on DioException catch (e) {
      _handleDioError(e);
    }
  }

  Future<Map<String, dynamic>> put(String path, {dynamic data}) async {
    try {
      final res = await _dio.put(path, data: data);
      return Map<String, dynamic>.from(_extractResponse(res) as Map);
    } on DioException catch (e) {
      _handleDioError(e);
    }
  }

  Future<Map<String, dynamic>> patch(String path, {dynamic data}) async {
    try {
      final res = await _dio.patch(path, data: data);
      return Map<String, dynamic>.from(_extractResponse(res) as Map);
    } on DioException catch (e) {
      _handleDioError(e);
    }
  }

  Future<Map<String, dynamic>> delete(String path) async {
    try {
      final res = await _dio.delete(path);
      return Map<String, dynamic>.from(_extractResponse(res) as Map);
    } on DioException catch (e) {
      _handleDioError(e);
    }
  }

  Future<Map<String, dynamic>> uploadMultipart(
    String path, {
    String method = 'POST',
    Map<String, dynamic>? fields,
    String fileField = 'file',
    List<XFile> files = const [],
  }) async {
    try {
      final formMap = <String, dynamic>{...?fields};
      if (files.length == 1) {
        final f = files.first;
        final bytes = await f.readAsBytes();
        formMap[fileField] = MultipartFile.fromBytes(
          bytes,
          filename: f.name.isNotEmpty ? f.name : 'upload.jpg',
        );
      } else if (files.length > 1) {
        final multi = <MultipartFile>[];
        for (final f in files) {
          final bytes = await f.readAsBytes();
          multi.add(MultipartFile.fromBytes(bytes, filename: f.name.isNotEmpty ? f.name : 'upload.jpg'));
        }
        formMap[fileField] = multi;
      }

      final formData = FormData.fromMap(formMap);
      final res = method == 'PUT'
          ? await _dio.put(path, data: formData)
          : await _dio.post(path, data: formData);
      return Map<String, dynamic>.from(_extractResponse(res) as Map);
    } on DioException catch (e) {
      _handleDioError(e);
    }
  }
}
