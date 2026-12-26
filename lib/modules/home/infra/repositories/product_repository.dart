import 'package:ecommerce/modules/home/domain/entities/product_entity.dart';
import 'package:ecommerce/modules/home/domain/repositories/product_repository_interface.dart';
import 'package:ecommerce/modules/home/infra/datasources/product_datasource_interface.dart';
import 'package:ecommerce/modules/home/infra/datasources/product_local_datasource_interface.dart';

class ProductRepository implements IProductRepository {

  final IProductDataSource _remote;
  final IProductLocalDataSource _local;

  ProductRepository(this._remote, this._local);

  @override
  Future<List<ProductEntity>> getProducts() => _remote.getProducts();

  @override
  Future<List<ProductEntity>> getFilteredProducts({required String value}) =>
      _remote.getFilteredProducts(value: value);

  @override
  Future<List<ProductEntity>> getFavorites() => _local.getFavorites();

  @override
  Future<void> saveFavorite({required ProductEntity product}) =>
      _local.saveFavorite(product: product);

  @override
  Future<void> removeFavorite({required ProductEntity product}) =>
      _local.removeFavorite(product: product);
}
