import 'dart:async';

import 'package:ecommerce/modules/home/domain/entities/product_entity.dart';
import 'package:ecommerce/modules/home/domain/usecases/get_favorites_usecase.dart';
import 'package:ecommerce/modules/home/domain/usecases/get_filtered_products_usecase.dart';
import 'package:ecommerce/modules/home/domain/usecases/get_products_usecase.dart';
import 'package:ecommerce/modules/home/domain/usecases/remove_favorite_usecase.dart';
import 'package:ecommerce/modules/home/domain/usecases/save_favorite_usecase.dart';
import 'package:ecommerce/modules/home/presentation/stores/home_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

void main() {
  late FakeProductRepository repository;
  late HomeStore store;

  setUp(() {
    repository = FakeProductRepository();
    store = HomeStore(
        getProducts: GetProductsUseCase(repository: repository),
        getFilteredProducts: GetFilteredProductsUseCase(repository: repository),
        getFavorites: GetFavoritesUseCase(repository: repository),
        saveFavorite: SaveFavoritesUseCase(repository: repository),
        deleteFavorite: RemoveFavoritesUseCase(repository: repository));
  });

  const afterDebounce = Duration(milliseconds: 501);

  group("Loading", () {
    test("loads products and favorites", () async {
      repository.onGetProducts = () async => [product(id: 1), product(id: 2)];
      repository.onGetFavorites = () async => [product(id: 2)];

      await store.init();

      expect(store.productsFiltered, hasLength(2));
      expect(store.favorites.single.id, 2);
      expect(store.loading, false);
    });

    test("a failure on favorites does not hide the products", () async {
      repository.onGetProducts = () async => [product()];
      repository.onGetFavorites = () async => throw Exception("storage");

      await store.init();

      expect(store.productsFiltered, hasLength(1));
      expect(store.errorMessage, isEmpty);
    });
  });

  group("Search", () {
    testWidgets("filters immediately and calls the API once, after typing stops", (tester) async {
      repository.onGetProducts = () async => [product(id: 1, title: "Playstation"), product(id: 2, title: "Jacket")];
      await store.init();

      for (final text in ["p", "pl", "PLAY"]) {
        store.setFilter(text);
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(store.productsFiltered.map((e) => e.id), [1]);
      expect(repository.searches, isEmpty);

      await tester.pump(afterDebounce);

      expect(repository.searches, ["PLAY"]);
    });

    testWidgets("finds a product that was not in the initial list", (tester) async {
      repository.onSearch = (_) async => [product(id: 9, title: "New item")];

      store.setFilter("new");
      await tester.pump(afterDebounce);

      expect(store.productsFiltered.single.id, 9);
    });

    testWidgets("ignores the late answer of an old search", (tester) async {
      final Map<String, Completer<List<ProductEntity>>> answers = {"a": Completer(), "ab": Completer()};
      repository.onSearch = (value) => answers[value]!.future;

      store.setFilter("a");
      await tester.pump(afterDebounce);
      store.setFilter("ab");
      await tester.pump(afterDebounce);

      answers["ab"]!.complete([product(id: 2, title: "ab new")]);
      await tester.pump();
      answers["a"]!.complete([product(id: 1, title: "ab old")]);
      await tester.pump();

      expect(store.productsFiltered.map((e) => e.id), [2]);
    });

    testWidgets("clearing the field cancels the search and removes the error", (tester) async {
      repository.onGetProducts = () async => [product()];
      repository.onSearch = (_) async => throw Exception("offline");
      await store.init();

      store.setFilter("x");
      await tester.pump(afterDebounce);
      expect(store.errorMessage, isNotEmpty);

      store.setFilter("");
      await tester.pump(afterDebounce);

      expect(store.errorMessage, isEmpty);
      expect(store.productsFiltered, hasLength(1));
      expect(repository.searches, ["x"]);
    });
  });

  group("Favorites", () {
    test("does not duplicate", () async {
      await store.addFavorite(value: product());
      await store.addFavorite(value: product());

      expect(store.favorites, hasLength(1));
    });

    test("undoes the change when saving fails", () async {
      repository.onWrite = () async => throw Exception("disk");

      final Future<void> saving = store.addFavorite(value: product());
      expect(store.favorites, hasLength(1));
      await saving;

      expect(store.favorites, isEmpty);
    });

    test("restores the item in place when removing fails", () async {
      repository.onGetFavorites = () async => [product(id: 1), product(id: 2), product(id: 3)];
      await store.init();
      repository.onWrite = () async => throw Exception("disk");

      await store.removeFavorite(value: product(id: 2));

      expect(store.favorites.map((e) => e.id), [1, 2, 3]);
    });
  });
}
