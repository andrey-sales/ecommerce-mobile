import 'package:ecommerce/modules/home/domain/tags/product_page_tags.dart';
import 'package:ecommerce/modules/home/presentation/components/home_loading_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {

  Future<void> pump(WidgetTester tester, String filter) => tester.pumpWidget(
      MaterialApp(home: Scaffold(body: HomeLoadingWidget(filter: filter))));

  testWidgets("shows what is being searched", (tester) async {
    await pump(tester, "Playstation");

    expect(find.byKey(Key(ProductPageTAGs.homeLoadingIndicator)), findsOneWidget);
    expect(find.text("Searching for Playstation ..."), findsOneWidget);
  });

  testWidgets("shows a generic text without filter", (tester) async {
    await pump(tester, "");

    expect(find.text("Searching Products..."), findsOneWidget);
  });
}
