import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:infocare_crm/services/api_service.dart';

/// Hand-written Dio adapter: routes "METHOD /path" to a canned JSON response.
class FakeAdapter implements HttpClientAdapter {
  final Map<String, ResponseBody Function(RequestOptions)> routes = {};
  final List<RequestOptions> requests = [];

  void on(String key, Object? body, {int status = 200}) {
    routes[key] = (_) => ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final h = routes['${options.method} ${options.path}'];
    if (h != null) return h(options);
    return ResponseBody.fromString(
      jsonEncode({'message': 'not found'}),
      404,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

ApiService makeApi(FakeAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'http://fake/api'))
    ..httpClientAdapter = adapter;
  return ApiService(dio: dio);
}
