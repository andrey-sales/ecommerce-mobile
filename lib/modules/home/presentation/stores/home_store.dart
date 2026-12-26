import 'dart:async';
import 'dart:developer';

import 'package:ecommerce/modules/home/domain/entities/product_entity.dart';
import 'package:ecommerce/modules/home/domain/usecases/get_favorites_usecase.dart';
import 'package:ecommerce/modules/home/domain/usecases/get_filtered_products_usecase.dart';
import 'package:ecommerce/modules/home/domain/usecases/get_products_usecase.dart';
import 'package:ecommerce/modules/home/domain/usecases/remove_favorite_usecase.dart';
import 'package:ecommerce/modules/home/domain/usecases/save_favorite_usecase.dart';
import 'package:mobx/mobx.dart';

part 'home_store.g.dart';

class HomeStore extends HomeStoreBase with _$HomeStore {
  HomeStore({
    required super.getProducts,
    required super.getFilteredProducts,
    required super.getFavorites,
    required super.saveFavorite,
    required super.deleteFavorite});
}

abstract class HomeStoreBase with Store {

  static const Duration debounceTime = Duration(milliseconds: 500);

  final GetProductsUseCase _getProducts;
  final GetFilteredProductsUseCase _getFilteredProducts;
  final GetFavoritesUseCase _getFavorites;
  final SaveFavoritesUseCase _saveFavorite;
  final RemoveFavoritesUseCase _deleteFavorite;

  HomeStoreBase({
    required GetProductsUseCase getProducts,
    required GetFilteredProductsUseCase getFilteredProducts,
    required GetFavoritesUseCase getFavorites,
    required SaveFavoritesUseCase saveFavorite,
    required RemoveFavoritesUseCase deleteFavorite})
      : _getProducts = getProducts,
        _getFilteredProducts = getFilteredProducts,
        _getFavorites = getFavorites,
        _saveFavorite = saveFavorite,
        _deleteFavorite = deleteFavorite;

  Timer? _debounce;

  int _searchId = 0;

  @observable
  String filter = "";

  @observable
  String errorMessage = "";

  @observable
  bool loading = false;

  @observable
  ObservableList<ProductEntity> products = <ProductEntity>[].asObservable();

  @observable
  ObservableList<ProductEntity> productsSearching = <ProductEntity>[].asObservable();

  @observable
  ObservableList<ProductEntity> favorites = <ProductEntity>[].asObservable();

  @computed
  List<ProductEntity> get productsFiltered {
    if (filter.isEmpty) { return products; }

    final List<ProductEntity> source = productsSearching.isNotEmpty ? productsSearching : products;

    return source.where((e) => e.title.toLowerCase().contains(filter.toLowerCase())).toList();
  }

  @action
  void setErrorMessage(String value) => errorMessage = value;

  @action
  void setLoading(bool value) => loading = value;

  @action
  Future<void> init() async {
    await loadProducts();
    await loadFavorites();
  }

  @action
  Future<void> loadProducts() async {
    setLoading(true);
    setErrorMessage("");

    try {
      products = (await _getProducts()).asObservable();
    } catch (e) { setErrorMessage(e.toString()); } finally { setLoading(false); }
  }

  @action
  Future<void> loadFavorites() async {
    try {
      favorites = (await _getFavorites()).asObservable();
    } catch (e, s) { log("Failure to load favorites", error: e, stackTrace: s); }
  }

  @action
  void setFilter(String value) {
    filter = value;

    _debounce?.cancel();
    final int id = ++_searchId;

    if (value.isEmpty) {
      productsSearching = <ProductEntity>[].asObservable();

      if (products.isEmpty) { loadProducts(); }
      else {
        setErrorMessage("");
        setLoading(false);
      }
      return;
    }

    _debounce = Timer(debounceTime, () => _search(value, id));
  }

  Future<void> _search(String value, int id) async {
    setLoading(true);
    setErrorMessage("");

    try {
      final List<ProductEntity> result = await _getFilteredProducts(value: value);

      if (id == _searchId) { _setProductsSearching(result); }
    }
    catch (e) { if (id == _searchId) { setErrorMessage(e.toString()); } }
    finally { if (id == _searchId) { setLoading(false); } }
  }

  @action
  void _setProductsSearching(List<ProductEntity> value) => productsSearching = value.asObservable();

  @action
  Future<void> addFavorite({required ProductEntity value}) async {
    if (favorites.contains(value)) { return; }

    favorites.add(value);

    try {
      await _saveFavorite(product: value);
    } catch (e, s) {
      log("Failure to save favorite", error: e, stackTrace: s);
      favorites.remove(value);
    }
  }

  @action
  Future<void> removeFavorite({required ProductEntity value}) async {
    final int index = favorites.indexOf(value);
    if (index < 0) { return; }

    favorites.removeAt(index);

    try {
      await _deleteFavorite(product: value);
    } catch (e, s) {
      log("Failure to remove favorite", error: e, stackTrace: s);
      if (!favorites.contains(value)) { favorites.insert(index.clamp(0, favorites.length), value); }
    }
  }

  void dispose() {
    _debounce?.cancel();
    _searchId++;
  }
}
