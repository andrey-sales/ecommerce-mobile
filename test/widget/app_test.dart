import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:ecommerce/modules/app_module.dart';
import 'package:ecommerce/modules/app_widget.dart';
import 'package:ecommerce/modules/home/domain/tags/details_page_tags.dart';
import 'package:ecommerce/modules/home/domain/tags/favorite_page_tags.dart';
import 'package:ecommerce/modules/home/domain/tags/product_page_tags.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

class _NoImages implements BaseCacheManager {
  @override
  Stream<FileResponse> getFileStream(String url, {String? key, Map<String, String>? headers, bool withProgress = false}) =>
      StreamController<FileResponse>().stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  testWidgets("lists, opens details, favorites and shows it on Favorites", (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    CachedNetworkImageProvider.defaultCacheManager = _NoImages();
    FlutterSecureStorage.setMockInitialValues({});

    final dio = Dio()..httpClientAdapter = FakeHttpAdapter(
        (_) async => FakeHttpAdapter.json([productMap(id: 1, title: "Playstation"), productMap(id: 2, title: "Jacket")]));

    Future<void> settle() async {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    await tester.pumpWidget(ModularApp(module: AppModule(dio: dio), child: const AppWidget()));
    await settle();
    await settle();

    expect(find.text("Playstation"), findsOneWidget);
    expect(find.text("Jacket"), findsOneWidget);

    await tester.tap(find.byKey(Key("${ProductPageTAGs.homeItem}_0")));
    await settle();
    await tester.tap(find.byKey(Key(DetailsPageTAGs.favoriteBT)));
    await settle();
    await tester.tap(find.byKey(Key(DetailsPageTAGs.backButton)));
    await settle();
    await tester.tap(find.byKey(Key(ProductPageTAGs.headerFavoriteBT)));
    await settle();

    expect(find.byKey(Key("${FavoritePageTAGs.item}_1")), findsOneWidget);
    expect(find.byKey(Key("${FavoritePageTAGs.item}_2")), findsNothing);
  });
}
