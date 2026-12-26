import 'package:dio/dio.dart';
import 'package:ecommerce/modules/home/domain/repositories/product_repository_interface.dart';
import 'package:ecommerce/modules/home/infra/datasources/product_datasource_interface.dart';
import 'package:ecommerce/modules/home/infra/datasources/product_local_datasource_interface.dart';
import 'package:ecommerce/modules/home/details/presentation/product_details_page.dart';
import 'package:ecommerce/modules/home/domain/mappers/router_mapper.dart';
import 'package:ecommerce/modules/home/domain/usecases/get_favorites_usecase.dart';
import 'package:ecommerce/modules/home/domain/usecases/get_filtered_products_usecase.dart';
import 'package:ecommerce/modules/home/domain/usecases/get_products_usecase.dart';
import 'package:ecommerce/modules/home/domain/usecases/remove_favorite_usecase.dart';
import 'package:ecommerce/modules/home/domain/usecases/save_favorite_usecase.dart';
import 'package:ecommerce/modules/home/external/local/product_local_datasource.dart';
import 'package:ecommerce/modules/home/external/remote/product_remote_datasource.dart';
import 'package:ecommerce/modules/home/home_page.dart';
import 'package:ecommerce/modules/home/infra/repositories/product_repository.dart';
import 'package:ecommerce/modules/home/presentation/stores/home_store.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class HomeModule extends Module {

  @override
  void binds(i) {

    i.addLazySingleton<IProductDataSource>(() => ProductRemoteDataSource(Modular.get<Dio>()));
    i.addLazySingleton<IProductLocalDataSource>(() => ProductLocalDataSource(Modular.get<FlutterSecureStorage>()));

    i.addLazySingleton<IProductRepository>(() => ProductRepository(i.get<IProductDataSource>(), i.get<IProductLocalDataSource>()));

    i.add<GetProductsUseCase>(() => GetProductsUseCase(repository: i.get<IProductRepository>()));
    i.add<GetFilteredProductsUseCase>(() => GetFilteredProductsUseCase(repository: i.get<IProductRepository>()));
    i.add<GetFavoritesUseCase>(() => GetFavoritesUseCase(repository: i.get<IProductRepository>()));
    i.add<SaveFavoritesUseCase>(() => SaveFavoritesUseCase(repository: i.get<IProductRepository>()));
    i.add<RemoveFavoritesUseCase>(() => RemoveFavoritesUseCase(repository: i.get<IProductRepository>()));

    i.add<HomeStore>(() => HomeStore(
        getProducts: i.get<GetProductsUseCase>(),
        getFilteredProducts: i.get<GetFilteredProductsUseCase>(),
        getFavorites: i.get<GetFavoritesUseCase>(),
        saveFavorite: i.get<SaveFavoritesUseCase>(),
        deleteFavorite: i.get<RemoveFavoritesUseCase>()));
  }

  @override
  void routes(r) {
    r.child(Modular.initialRoute, child: (context) => HomePage());
    r.child(RouterMapper.details, child: (context) => ProductDetailsPage(store: r.args.data[0], product: r.args.data[1]));
  }
}