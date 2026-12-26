import 'package:ecommerce/modules/home/external/local/product_local_datasource.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group("ProductLocalDataSource", () {
    late ProductLocalDataSource datasource;

    setUp(() {
      FlutterSecureStorage.setMockInitialValues({});
      datasource = ProductLocalDataSource(const FlutterSecureStorage());
    });

    test("starts empty", () async {
      expect(await datasource.getFavorites(), isEmpty);
    });

    test("saves and reads a favorite with all its fields", () async {
      await datasource.saveFavorite(product: product(id: 7));

      final favorites = await datasource.getFavorites();

      expect(favorites.single.toMap(), productMap(id: 7));
    });

    test("does not save the same product twice", () async {
      await datasource.saveFavorite(product: product());
      await datasource.saveFavorite(product: product());

      expect(await datasource.getFavorites(), hasLength(1));
    });

    test("removes only the chosen product", () async {
      await datasource.saveFavorite(product: product(id: 1));
      await datasource.saveFavorite(product: product(id: 2));
      await datasource.removeFavorite(product: product(id: 1));

      expect((await datasource.getFavorites()).map((e) => e.id), [2]);
    });

    test("simultaneous writes do not overwrite each other", () async {
      await Future.wait([
        for (int id = 1; id <= 5; id++) datasource.saveFavorite(product: product(id: id)),
      ]);

      expect((await datasource.getFavorites()).map((e) => e.id), [1, 2, 3, 4, 5]);
    });
  });
}
