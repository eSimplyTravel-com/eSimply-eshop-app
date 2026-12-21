import "dart:async";
import "dart:convert";
import "dart:io";

import "package:easy_localization/easy_localization.dart";
import "package:esim_open_source/domain/data/response/bundles/bundle_category_response_model.dart";
import "package:esim_open_source/domain/data/response/bundles/bundle_response_model.dart";
import "package:esim_open_source/domain/data/response/bundles/country_response_model.dart";
import "package:esim_open_source/domain/util/resource.dart";
import "package:esim_open_source/presentation/models/promo_plan.dart";
import "package:esim_open_source/presentation/theme/theme_setup.dart";
import "package:esim_open_source/presentation/widgets/apply_promo_code_view.dart";
import "package:esim_open_source/presentation/widgets/promo_country_help.dart";
import "package:esim_open_source/translations/locale_keys.g.dart";
import "package:flutter/material.dart";
import "package:flutter/rendering.dart";
import "package:flutter_test/flutter_test.dart";

import "../../helpers/view_helper.dart";

class _Translations extends AssetLoader {
  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async =>
      jsonDecode(File("$path/${locale.languageCode}.json").readAsStringSync())
          as Map<String, dynamic>;
}

Future<void> main() async {
  await prepareTest();
  setUp(setupTest);
  tearDown(tearDownTest);
  tearDownAll(tearDownAllTest);

  final CountryResponseModel france =
      CountryResponseModel(country: "France", iso3Code: "FRA");
  final CountryResponseModel australia =
      CountryResponseModel(country: "Australia", iso3Code: "AUS");

  Future<void> render(
    WidgetTester tester, {
    String language = "en",
    CountryResponseModel? selected,
    String size = "5 GB",
    bool expanded = true,
    bool applied = false,
    bool mismatch = true,
    LoadPromoPlan? loadPlan,
    ValueChanged<PromoPlan>? onSelected,
  }) async {
    tester.view.physicalSize = const Size(340, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final Locale locale = Locale(language);
    final TextEditingController input = TextEditingController(text: "TEST");
    addTearDown(input.dispose);
    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: <Locale>[locale],
        startLocale: locale,
        saveLocale: false,
        path: "assets/translations/open_source",
        assetLoader: _Translations(),
        child: Builder(
          builder: (BuildContext context) => MaterialApp(
            locale: context.locale,
            supportedLocales: context.supportedLocales,
            localizationsDelegates: context.localizationDelegates,
            theme: getThemes().first,
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(15),
                child: Builder(
                  builder: (BuildContext context) => ApplyPromoCode(
                    controller: input,
                    buttonText: LocaleKeys.promoCodeView_buttonText.tr(),
                    isFieldEnabled: !applied,
                    textFieldIcon: Icons.error_outline,
                    textFieldBorderColor: Colors.red,
                    message: applied
                        ? LocaleKeys.promoCodeView_freeApplied.tr()
                        : "Other error",
                    callback: (String _) {},
                    expandedCallBack: () {},
                    isExpanded: expanded,
                    guidance: mismatch
                        ? PromoCountryHelp(
                            coveredCountries: const <String>{"FRA", "USA"},
                            loadPlan: loadPlan ??
                                (_, __) => fail("Unexpected lookup"),
                            onSelected:
                                onSelected ?? (_) => fail("Unexpected switch"),
                            countries: <CountryResponseModel>[
                              france,
                              for (int i = 0; i < 27; i++)
                                CountryResponseModel(
                                  country: "Test country $i",
                                ),
                              CountryResponseModel(
                                country: "United States",
                                iso3Code: "USA",
                              ),
                            ],
                            plan: BundleResponseModel(
                              bundleCode: "plan",
                              gprsLimitDisplay: size,
                              countCountries: 1,
                              bundleCategory: BundleCategoryResponseModel(
                                type: selected == null ? "REGION" : "COUNTRY",
                              ),
                              countries: <CountryResponseModel>[
                                if (selected != null) selected,
                              ],
                            ),
                          )
                        : null,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets("French confirmation can wrap on a narrow phone",
      (WidgetTester tester) async {
    await render(tester, language: "fr", mismatch: false, applied: true);
    final RenderParagraph label = tester.renderObject<RenderParagraph>(
      find.text(LocaleKeys.promoCodeView_freeApplied.tr()),
    );
    expect(
      label.size.height,
      greaterThanOrEqualTo(label.getMaxIntrinsicHeight(label.size.width)),
    );
  });

  testWidgets("closed promo has no guidance", (WidgetTester tester) async {
    await render(tester, expanded: false);
    expect(find.byType(PromoCountryHelp), findsNothing);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets("ordinary errors keep their own message",
      (WidgetTester tester) async {
    await render(tester, mismatch: false);
    expect(find.byType(PromoCountryHelp), findsNothing);
    expect(find.text("Other error"), findsOneWidget);
  });

  testWidgets("an eligible destination gets a plan size hint",
      (WidgetTester tester) async {
    await render(tester, selected: france);
    expect(find.textContaining("France is included"), findsOneWidget);
    expect(find.textContaining("1 GB"), findsOneWidget);
    expect(find.text("Other error"), findsNothing);
  });

  testWidgets("a rejected 1 GB plan does not suggest the same size",
      (WidgetTester tester) async {
    await render(tester, selected: france, size: "1024 MB");
    expect(find.text(LocaleKeys.promoCodeView_otherPlan.tr()), findsOneWidget);
    expect(find.textContaining("France is included"), findsNothing);
  });

  testWidgets("a regional plan gets the single-country rule",
      (WidgetTester tester) async {
    await render(tester);
    expect(find.textContaining("single eligible country"), findsOneWidget);
  });

  final PromoPlan selection = (
    country: france,
    original: BundleResponseModel(price: 4),
    discounted: BundleResponseModel(price: 0),
    code: "TEST",
    revision: 1,
  );

  testWidgets("selecting a search result retries in place and switches once",
      (WidgetTester tester) async {
    int attempts = 0;
    final List<PromoPlan> applied = <PromoPlan>[];
    await render(
      tester,
      onSelected: applied.add,
      loadPlan: (CountryResponseModel country, _) async {
        expect(country, france);
        if (++attempts == 1) {
          return Resource<PromoPlan>.error("Please retry");
        }
        return Resource<PromoPlan>.success(selection, message: null);
      },
    );
    await tester.tap(find.text(LocaleKeys.promoCodeView_seeCountries.tr()));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(TextField),
      ),
      "fra",
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text("France"));
    await tester.pumpAndSettle();
    expect(find.text("Please retry"), findsOneWidget);
    expect(find.text("fra"), findsOneWidget);
    expect(applied, isEmpty);
    await tester.tap(find.text("France"));
    await tester.pumpAndSettle();
    expect(applied, <PromoPlan>[selection]);
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets("repeat taps are ignored and closing cancels a pending switch",
      (WidgetTester tester) async {
    final Completer<Resource<PromoPlan>> pending =
        Completer<Resource<PromoPlan>>();
    int attempts = 0;
    await render(
      tester,
      loadPlan: (_, __) {
        attempts++;
        return pending.future;
      },
    );
    await tester.tap(find.text(LocaleKeys.promoCodeView_seeCountries.tr()));
    await tester.pumpAndSettle();
    await tester.tap(find.text("France"));
    await tester.tap(find.text("France"));
    await tester.pump();
    expect(attempts, 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byType(CloseButton));
    pending.complete(Resource<PromoPlan>.success(selection, message: null));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text("TEST"), findsOneWidget);
  });

  for (final String language in <String>["en", "fr", "ar"]) {
    testWidgets(
        "search this code’s countries and return to checkout ($language)",
        (WidgetTester tester) async {
      await render(tester, language: language, selected: australia);
      expect(find.textContaining("Australia"), findsOneWidget);
      expect(find.text("Other error"), findsNothing);
      expect(find.text(LocaleKeys.promoCodeView_buttonText.tr()), findsNothing);
      final Finder link = find.text(LocaleKeys.promoCodeView_seeCountries.tr());
      await tester.tap(link);
      await tester.pumpAndSettle();
      expect(find.text("France"), findsOneWidget);

      expect(find.text("Australia"), findsNothing);
      final Finder search = find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(TextField),
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.enterText(search, "USA");
      await tester.pumpAndSettle();
      expect(find.text("United States"), findsOneWidget);
      expect(find.text("France"), findsNothing);
      await tester.enterText(search, "Australia");
      await tester.pumpAndSettle();
      expect(
        find.text(LocaleKeys.promoCodeView_noMatches.tr()),
        findsOneWidget,
      );
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      expect(find.text("TEST"), findsOneWidget);
      expect(link, findsOneWidget);
    });
  }
}
