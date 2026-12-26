import 'dart:async';
import 'dart:isolate';

import 'package:dio/dio.dart';
import 'package:ecommerce/modules/home/domain/entities/product_entity.dart';
import 'package:ecommerce/modules/home/domain/exceptions/api_error_exception.dart';
import 'package:ecommerce/modules/home/domain/exceptions/server_exception.dart';
import 'package:ecommerce/modules/home/domain/exceptions/timeout_search_exception.dart';
import 'package:ecommerce/modules/home/domain/exceptions/unknown_exception.dart';
import 'package:ecommerce/modules/home/domain/mappers/exception_message_mapper.dart';
import 'package:ecommerce/modules/home/infra/datasources/product_datasource_interface.dart';

class ProductRemoteDataSource implements IProductDataSource {

  static const String _url = "https://fakestoreapi.com/products";
  static const Duration _timeout = Duration(seconds: 10);

  final Dio _dio;

  ProductRemoteDataSource(this._dio);

  @override
  Future<List<ProductEntity>> getProducts() => _fetch(
      timeoutMessage: ExceptionMessageMapper.timeoutError,
      apiMessage: ExceptionMessageMapper.apiError);

  @override
  Future<List<ProductEntity>> getFilteredProducts({required String value}) => _fetch(
      query: {"name": value},
      timeoutMessage: ExceptionMessageMapper.timeoutErrorSearch,
      apiMessage: ExceptionMessageMapper.apiErrorSearch);

  Future<List<ProductEntity>> _fetch({
    Map<String, dynamic>? query,
    required String timeoutMessage,
    required String apiMessage}) async {

    try {
      final Response response = await _dio.get(_url, queryParameters: query).timeout(_timeout);

      return await _parse(response.data);
    }
    on TimeoutException { throw TimeOutSearchException(timeoutMessage); }
    on DioException catch (e) {
      throw switch (e.type) {
        DioExceptionType.connectionError => ServerException(ExceptionMessageMapper.socketError),
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout => TimeOutSearchException(timeoutMessage),
        _ => APIErrorException(apiMessage),
      };
    }
    catch (_) { throw UnknownException(ExceptionMessageMapper.genericError); }
  }

  static Future<List<ProductEntity>> _parse(List<dynamic> data) =>
      Isolate.run(() => data.map((e) => ProductEntity.fromMap(e)).toList());
}
