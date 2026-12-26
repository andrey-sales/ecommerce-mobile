import 'dart:async';

import 'package:dio/dio.dart';
import 'package:ecommerce/modules/home/domain/entities/product_entity.dart';
import 'package:ecommerce/modules/home/domain/exceptions/api_error_exception.dart';
import 'package:ecommerce/modules/home/domain/exceptions/server_exception.dart';
import 'package:ecommerce/modules/home/domain/exceptions/timeout_search_exception.dart';
import 'package:ecommerce/modules/home/domain/exceptions/unknown_exception.dart';
import 'package:ecommerce/modules/home/domain/mappers/exception_message_mapper.dart';
import 'package:ecommerce/modules/home/external/remote/product_remote_datasource.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

void main() {

  group("ProductEntity", () {
    test("converts an int price to double", () {
      expect(ProductEntity.fromMap(productMap(price: 1)).price, isA<double>());
    });

    test("rejects a product without title", () {
      expect(() => ProductEntity.fromMap(productMap()..["title"] = null), throwsA(isA<TypeError>()));
    });
  });

  group("ProductRemoteDataSource", () {

    (ProductRemoteDataSource, FakeHttpAdapter) build(Future<ResponseBody> Function(RequestOptions) handler) {
      final adapter = FakeHttpAdapter(handler);
      return (ProductRemoteDataSource(Dio()..httpClientAdapter = adapter), adapter);
    }

    test("parses the product list", () async {
      final (datasource, _) = build((_) async => FakeHttpAdapter.json([productMap(id: 1), productMap(id: 2)]));

      expect((await datasource.getProducts()).map((e) => e.id), [1, 2]);
    });

    test("sends the search text encoded in the query", () async {
      final (datasource, adapter) = build((_) async => FakeHttpAdapter.json([]));

      await datasource.getFilteredProducts(value: "men & women");

      expect(adapter.requests.single.uri.queryParameters, {"name": "men & women"});
    });

    Matcher throwsMessage<T>(String message) =>
        throwsA(isA<T>().having((e) => e.toString(), "message", message));

    Future<ResponseBody> Function(RequestOptions) failWith(DioExceptionType type) =>
        (options) async => throw DioException(requestOptions: options, type: type);

    test("no connection", () {
      final (datasource, _) = build(failWith(DioExceptionType.connectionError));

      expect(datasource.getProducts(), throwsMessage<ServerException>(ExceptionMessageMapper.socketError));
    });

    for (final type in [DioExceptionType.connectionTimeout, DioExceptionType.sendTimeout, DioExceptionType.receiveTimeout]) {
      test("${type.name} shows a clean message", () {
        final (datasource, _) = build(failWith(type));

        expect(datasource.getProducts(), throwsMessage<TimeOutSearchException>(ExceptionMessageMapper.timeoutError));
        expect(datasource.getFilteredProducts(value: "a"),
            throwsMessage<TimeOutSearchException>(ExceptionMessageMapper.timeoutErrorSearch));
      });
    }

    testWidgets("gives up after 10 seconds without an answer", (tester) async {
      final (datasource, _) = build((_) => Completer<ResponseBody>().future);

      Object? error;
      unawaited(datasource.getProducts().then<void>((_) {}, onError: (Object e) { error = e; }));
      await tester.pump(const Duration(seconds: 11));

      expect(error, isA<TimeOutSearchException>());
    });

    test("HTTP 500", () {
      final (datasource, _) = build((_) async => FakeHttpAdapter.json({}, status: 500));

      expect(datasource.getProducts(), throwsMessage<APIErrorException>(ExceptionMessageMapper.apiError));
    });

    test("unexpected payload", () {
      final (datasource, _) = build((_) async => FakeHttpAdapter.json({"not": "a list"}));

      expect(datasource.getProducts(), throwsMessage<UnknownException>(ExceptionMessageMapper.genericError));
    });
  });
}
