import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:ecommerce/modules/home/domain/entities/product_entity.dart';
import 'package:ecommerce/modules/home/domain/repositories/product_repository_interface.dart';

Map<String, dynamic> productMap({int id = 1, String title = "Backpack", Object price = 109.95}) => {
  "id": id,
  "title": title,
  "price": price,
  "description": "Product Description",
  "category": "men's clothing",
  "image": "https://example.com/$id.jpg",
  "rating": {"rate": 3.9, "count": 120}
};

ProductEntity product({int id = 1, String title = "Backpack"}) =>
    ProductEntity.fromMap(productMap(id: id, title: title));

class FakeHttpAdapter implements HttpClientAdapter {

  final Future<ResponseBody> Function(RequestOptions options) handler;
  final List<RequestOptions> requests = [];

  FakeHttpAdapter(this.handler);

  static ResponseBody json(Object body, {int status = 200}) =>
      ResponseBody.fromString(jsonEncode(body), status,
          headers: {Headers.contentTypeHeader: [Headers.jsonContentType]});

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

class FakeProductRepository implements IProductRepository {

  Future<List<ProductEntity>> Function() onGetProducts = () async => [];
  Future<List<ProductEntity>> Function(String value) onSearch = (_) async => [];
  Future<List<ProductEntity>> Function() onGetFavorites = () async => [];
  Future<void> Function() onWrite = () async {};

  final List<String> searches = [];

  @override
  Future<List<ProductEntity>> getProducts() => onGetProducts();

  @override
  Future<List<ProductEntity>> getFilteredProducts({required String value}) {
    searches.add(value);
    return onSearch(value);
  }

  @override
  Future<List<ProductEntity>> getFavorites() => onGetFavorites();

  @override
  Future<void> saveFavorite({required ProductEntity product}) => onWrite();

  @override
  Future<void> removeFavorite({required ProductEntity product}) => onWrite();
}
