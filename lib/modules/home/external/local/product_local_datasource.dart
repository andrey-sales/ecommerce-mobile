import 'dart:convert';

import 'package:ecommerce/modules/home/domain/entities/product_entity.dart';
import 'package:ecommerce/modules/home/domain/mappers/local_storage_mapper.dart';
import 'package:ecommerce/modules/home/infra/datasources/product_local_datasource_interface.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ProductLocalDataSource implements IProductLocalDataSource {

  final FlutterSecureStorage _storage;

  ProductLocalDataSource(this._storage);

  Future<void> _lastWrite = Future.value();

  @override
  Future<List<ProductEntity>> getFavorites() async {
    final String? value = await _storage.read(key: LocalStorageMapper.favorites);

    if (value == null) { return []; }

    final List<dynamic> list = jsonDecode(value);
    return list.map((e) => ProductEntity.fromMap(e)).toList();
  }

  @override
  Future<void> saveFavorite({required ProductEntity product}) =>
      _update((favorites) => favorites.contains(product) ? favorites : [...favorites, product]);

  @override
  Future<void> removeFavorite({required ProductEntity product}) =>
      _update((favorites) => favorites.where((e) => e != product).toList());

  Future<void> _update(List<ProductEntity> Function(List<ProductEntity>) change) {
    final Future<void> write = _lastWrite.then((_) async {
      final List<ProductEntity> favorites = change(await getFavorites());

      await _storage.write(
          key: LocalStorageMapper.favorites,
          value: jsonEncode(favorites.map((e) => e.toMap()).toList()));
    });

    _lastWrite = write.catchError((_) {});

    return write;
  }
}
