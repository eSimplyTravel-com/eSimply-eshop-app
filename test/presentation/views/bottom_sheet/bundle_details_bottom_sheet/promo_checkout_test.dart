import "dart:async";
import "dart:convert";
import "dart:io";

import "package:easy_localization/easy_localization.dart";
import "package:esim_open_source/domain/data/request/related_search.dart";
import "package:esim_open_source/domain/data/response/bundles/bundle_assign_response_model.dart";
import "package:esim_open_source/domain/data/response/bundles/bundle_category_response_model.dart";
import "package:esim_open_source/domain/data/response/bundles/bundle_exists_response.dart";
import "package:esim_open_source/domain/data/response/bundles/bundle_response_model.dart";
import "package:esim_open_source/domain/data/response/bundles/country_response_model.dart";
import "package:esim_open_source/domain/repository/api_bundles_repository.dart";
import "package:esim_open_source/domain/repository/api_promotion_repository.dart";
import "package:esim_open_source/domain/repository/api_user_repository.dart";
import "package:esim_open_source/domain/repository/services/app_configuration_service.dart";
import "package:esim_open_source/domain/repository/services/local_storage_service.dart";
import "package:esim_open_source/domain/util/resource.dart";
import "package:esim_open_source/presentation/enums/payment_type.dart";
import "package:esim_open_source/presentation/reactive_service/bundles_data_service.dart";
import "package:esim_open_source/presentation/setup_bottom_sheet_ui.dart";
import "package:esim_open_source/presentation/theme/theme_setup.dart";
import "package:esim_open_source/presentation/views/bottom_sheet/bundle_details_bottom_sheet/bundle_detail_bottom_sheet_view.dart";
import "package:esim_open_source/presentation/views/bottom_sheet/bundle_details_bottom_sheet/bundle_detail_bottom_sheet_view_model.dart";
import "package:esim_open_source/translations/locale_keys.g.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart";
import "package:flutter_test/flutter_test.dart";
import "package:mockito/mockito.dart";
import "package:stacked_services/stacked_services.dart";

import "../../../../helpers/view_helper.dart";
import "../../../../helpers/view_model_helper.dart";
import "../../../../locator_test.dart";
import "../../../../locator_test.mocks.dart";

class _Translations extends AssetLoader {
  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async =>
      jsonDecode(File("$path/en.json").readAsStringSync())
          as Map<String, dynamic>;
}

BundleResponseModel _plan(String code, double price) {
  final bool france = code.startsWith("FR");
  const String icon = "assets/images/shared/flags/globalFlag.svg";
  final String name = france ? "France" : "Australia";
  return BundleResponseModel(
    bundleCode: code,
    displayTitle: name,
    displaySubtitle: "1 GB • 7 Days",
    validity: 7,
    validityLabel: "Day",
    icon: icon,
    countCountries: 1,
    bundleCategory: BundleCategoryResponseModel(type: "COUNTRY"),
    price: price,
    priceDisplay: "${price.toStringAsFixed(2)} EUR",
    gprsLimitDisplay: "1 GB",
    countries: <CountryResponseModel>[
      CountryResponseModel(
        country: name,
        iso3Code: france ? "FRA" : "AUS",
        icon: icon,
      ),
    ],
  );
}

Future<void> main() async {
  await prepareTest();
  final FontLoader font = FontLoader("Inter")
    ..addFont(rootBundle.load("assets/fonts/inter/Inter_18pt-Regular.ttf"));
  await font.load();
  final FontLoader heading = FontLoader("Graveure")
    ..addFont(rootBundle.load("assets/fonts/graveure/Graveure-Medium.otf"));
  await heading.load();
  setUp(() async {
    await setupTest();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel("flutter_keyboard_visibility"),
      (_) async => null,
    );
    onViewModelReadyMock(viewName: "BundleDetailBottomSheetView");
    await locator.unregister<BundleDetailBottomSheetViewModel>();
    locator.registerSingleton<BundleDetailBottomSheetViewModel>(
      BundleDetailBottomSheetViewModel(),
    );
    when(locator<BundlesDataService>().countries)
        .thenReturn(<CountryResponseModel>[]);
    when(
      locator<ApiPromotionRepository>().validatePromoCode(
        promoCode: "FREE",
        bundleCode: "AU1",
      ),
    ).thenAnswer(
      (_) async => Resource<BundleResponseModel?>.error(
        "Wrong plan",
        error: GeneralError(
          errorCode: 400,
          message: "Wrong plan",
          details: <String, dynamic>{
            "free1gbCountries": <String>["FRA", "BEL"],
            "free1gbDestinations": <String, dynamic>{
              "BEL": <String, String>{"id": "tag-be", "country": "Belgium"},
              "FRA": <String, String>{"id": "tag-fr", "country": "France"},
            },
          },
        ),
      ),
    );
  });
  tearDown(tearDownTest);
  tearDownAll(tearDownAllTest);

  Future<void> openCheckout(WidgetTester tester, {String saved = ""}) async {
    tester.view.physicalSize = const Size(340, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    when(
      locator<LocalStorageService>().getString(LocalStorageKeys.referralCode),
    ).thenReturn(saved);
    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const <Locale>[Locale("en")],
        startLocale: const Locale("en"),
        saveLocale: false,
        path: "assets/translations/open_source",
        assetLoader: _Translations(),
        child: Builder(
          builder: (BuildContext context) => MaterialApp(
            locale: context.locale,
            supportedLocales: context.supportedLocales,
            localizationsDelegates: context.localizationDelegates,
            theme: getThemes().first,
            home: KeyboardVisibilityProvider(
              child: Scaffold(
                body: BundleDetailBottomSheetView(
                  requestBase: SheetRequest<PurchaseBundleBottomSheetArgs>(
                    data: PurchaseBundleBottomSheetArgs(
                      null,
                      null,
                      _plan("AU1", 3),
                    ),
                  ),
                  completer: (_) {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String label) async {
    final Finder target = find.text(label);
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets("dismiss a saved mismatch without changing the paid plan",
      (WidgetTester tester) async {
    final LocalStorageService storage = locator<LocalStorageService>();
    when(storage.remove(LocalStorageKeys.referralCode))
        .thenAnswer((_) async => true);
    await openCheckout(tester, saved: "free");
    expect(find.text("See eligible countries"), findsOneWidget);
    await tap(tester, "Remove code");
    verify(storage.remove(LocalStorageKeys.referralCode)).called(1);
    expect(find.text("See eligible countries"), findsNothing);
    expect(find.byType(TextFormField), findsNothing);
    expect(find.text("3.00 EUR - Buy Now"), findsOneWidget);
  });

  Resource<BundleResponseModel?> expired() =>
      Resource<BundleResponseModel?>.error(
        "Expired",
        error: GeneralError(
          errorCode: 400,
          message: "Expired",
          details: <String, dynamic>{"invalidSavedCode": true},
        ),
      );

  void francePlans(List<BundleResponseModel> plans) {
    when(
      locator<ApiBundlesRepository>().getBundlesByCountries(
        countryCodes: "tag-fr",
        promoCandidates: true,
      ),
    ).thenAnswer(
      (_) async =>
          Resource<List<BundleResponseModel>>.success(plans, message: null),
    );
  }

  testWidgets("a covered country can be missing from the catalog",
      (WidgetTester tester) async {
    when(
      locator<ApiPromotionRepository>()
          .validatePromoCode(promoCode: "FREE", bundleCode: "AU1"),
    ).thenAnswer(
      (_) async => Resource<BundleResponseModel?>.error(
        "Wrong plan",
        error: GeneralError(
          errorCode: 400,
          message: "Wrong plan",
          details: <String, dynamic>{
            "free1gbCountries": <String>["FRA", "AUS"],
            "free1gbDestinations": <String, dynamic>{
              "FRA": <String, String>{"id": "tag-fr", "country": "France"},
            },
          },
        ),
      ),
    );
    await openCheckout(tester, saved: "FREE");
    expect(find.textContaining("Australia is included"), findsOneWidget);
    await tap(tester, "See eligible countries");
    expect(find.text("France"), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.widgetWithText(ListTile, "Australia"),
      ),
      findsNothing,
    );
  });

  testWidgets("a higher total requires consent again",
      (WidgetTester tester) async {
    when(
      locator<ApiPromotionRepository>()
          .validatePromoCode(promoCode: "DEAL", bundleCode: "AU1"),
    ).thenAnswer(
      (_) async => Resource<BundleResponseModel?>.success(
        _plan("AU1", 4),
        message: "10% off",
      ),
    );
    await openCheckout(tester);
    await tap(tester, LocaleKeys.bundleDetails_immediateSupplyConsent.tr());
    final BundleDetailBottomSheetViewModel vm =
        locator<BundleDetailBottomSheetViewModel>();
    expect(vm.isPurchaseButtonEnabled, isTrue);
    await tap(tester, "Apply Promo or Referral Code");
    await tester.enterText(find.byType(TextFormField), "DEAL");
    await tester.pumpAndSettle();
    await tap(tester, "Apply code");
    expect(find.text("4.00 EUR - Buy Now"), findsOneWidget);
    expect(
      find.text(LocaleKeys.promoCodeView_reviewPrice.tr()),
      findsOneWidget,
    );
    expect(vm.isSupplyConsentChecked, isFalse);
    expect(vm.isPurchaseButtonEnabled, isFalse);
  });

  testWidgets("clearing a replacement leaves the saved code intact",
      (WidgetTester tester) async {
    await openCheckout(tester, saved: "FREE");
    await tester.enterText(find.byType(TextFormField), "NEW");
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), "");
    await tester.pumpAndSettle();
    verifyNever(
      locator<LocalStorageService>().remove(LocalStorageKeys.referralCode),
    );
  });

  for (final bool picker in <bool>[true, false]) {
    testWidgets("show expiry at checkout and clear stale help (picker $picker)",
        (WidgetTester tester) async {
      final LocalStorageService store = locator<LocalStorageService>();
      when(store.remove(LocalStorageKeys.referralCode))
          .thenAnswer((_) async => true);
      if (picker) {
        francePlans(<BundleResponseModel>[_plan("FR1", 3)]);
        when(
          locator<ApiPromotionRepository>()
              .validatePromoCode(promoCode: "FREE", bundleCode: "FR1"),
        ).thenAnswer((_) async => expired());
        await openCheckout(tester, saved: "FREE");
        await tap(tester, "See eligible countries");
        await tap(tester, "France");
      } else {
        int calls = 0;
        when(
          locator<ApiPromotionRepository>()
              .validatePromoCode(promoCode: "FREE", bundleCode: "AU1"),
        ).thenAnswer((_) async {
          if (++calls == 1) {
            return Resource<BundleResponseModel?>.error(
              "timeout",
              error: GeneralError(errorCode: 503, message: "timeout"),
            );
          }
          return expired();
        });
        await openCheckout(tester, saved: "FREE");
        expect(find.text("Remove code"), findsOneWidget);
        await tap(tester, "Apply code");
      }
      verify(store.remove(LocalStorageKeys.referralCode)).called(1);
      expect(find.text("Expired"), findsOneWidget);
      expect(find.text("See eligible countries"), findsNothing);
      expect(find.byType(CloseButton), findsNothing);
      expect(find.byType(TextFormField), findsOneWidget);
      expect(find.text("3.00 EUR - Buy Now"), findsOneWidget);
    });
  }

  testWidgets("an inactive offer closes stale guidance but can be retried",
      (WidgetTester tester) async {
    francePlans(<BundleResponseModel>[_plan("FR1", 3)]);
    when(
      locator<ApiPromotionRepository>().validatePromoCode(
        promoCode: "FREE",
        bundleCode: "FR1",
      ),
    ).thenAnswer(
      (_) async => Resource<BundleResponseModel?>.error(
        "Not active",
        error: GeneralError(message: "Not active", errorCode: 400),
      ),
    );
    await openCheckout(tester, saved: "FREE");
    await tap(tester, "See eligible countries");
    await tap(tester, "France");
    expect(find.text("Not active"), findsOneWidget);
    expect(find.text("See eligible countries"), findsNothing);
    expect(find.text("Remove code"), findsOneWidget);
    expect(find.byType(CloseButton), findsNothing);
    verifyNever(
      locator<LocalStorageService>().remove(LocalStorageKeys.referralCode),
    );
  });

  testWidgets("closing the picker stops validation after catalog lookup",
      (WidgetTester tester) async {
    final Completer<Resource<List<BundleResponseModel>>> pending =
        Completer<Resource<List<BundleResponseModel>>>();
    when(
      locator<ApiBundlesRepository>().getBundlesByCountries(
        countryCodes: "tag-fr",
        promoCandidates: true,
      ),
    ).thenAnswer((_) => pending.future);
    await openCheckout(tester, saved: "FREE");
    await tap(tester, "See eligible countries");
    await tester.tap(find.text("France"));
    await tester.pump();
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    pending.complete(
      Resource<List<BundleResponseModel>>.success(
        <BundleResponseModel>[_plan("FR1", 3)],
        message: null,
      ),
    );
    await tester.pumpAndSettle();
    verifyNever(
      locator<ApiPromotionRepository>()
          .validatePromoCode(promoCode: "FREE", bundleCode: "FR1"),
    );
    expect(find.text("3.00 EUR - Buy Now"), findsOneWidget);
  });

  testWidgets("an expired response after dismissal cannot clear the code",
      (WidgetTester tester) async {
    francePlans(<BundleResponseModel>[_plan("FR1", 3)]);
    final Completer<Resource<BundleResponseModel?>> pending =
        Completer<Resource<BundleResponseModel?>>();
    when(
      locator<ApiPromotionRepository>()
          .validatePromoCode(promoCode: "FREE", bundleCode: "FR1"),
    ).thenAnswer((_) => pending.future);
    await openCheckout(tester, saved: "FREE");
    await tap(tester, "See eligible countries");
    await tester.tap(find.text("France"));
    await tester.pump();
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    pending.complete(expired());
    await tester.pumpAndSettle();
    verifyNever(
      locator<LocalStorageService>().remove(LocalStorageKeys.referralCode),
    );
    expect(find.text("See eligible countries"), findsOneWidget);
  });

  testWidgets("a withdrawn candidate does not hide a second free plan",
      (WidgetTester tester) async {
    francePlans(<BundleResponseModel>[_plan("FR1", 3), _plan("FR2", 4)]);
    when(
      locator<ApiPromotionRepository>()
          .validatePromoCode(promoCode: "FREE", bundleCode: "FR1"),
    ).thenAnswer(
      (_) async => Resource<BundleResponseModel?>.error(
        "Withdrawn",
        error: GeneralError(
          errorCode: 400,
          message: "Withdrawn",
          details: <String, dynamic>{"bundleUnavailable": true},
        ),
      ),
    );
    when(
      locator<ApiPromotionRepository>()
          .validatePromoCode(promoCode: "FREE", bundleCode: "FR2"),
    ).thenAnswer(
      (_) async => Resource<BundleResponseModel?>.success(
        _plan("FR2", 0),
        message: null,
      ),
    );
    await openCheckout(tester, saved: "FREE");
    await tap(tester, "See eligible countries");
    await tap(tester, "France");
    expect(
      locator<BundleDetailBottomSheetViewModel>().bundle?.bundleCode,
      "FR2",
    );
    expect(find.text("0.00 EUR - Buy Now"), findsOneWidget);
  });

  for (final bool retry in <bool>[false, true]) {
    testWidgets(
        "switch country and submit only the confirmed free plan (retry $retry)",
        (WidgetTester tester) async {
      when(
        locator<ApiBundlesRepository>().getBundlesByCountries(
          countryCodes: "tag-fr",
          promoCandidates: true,
        ),
      ).thenAnswer(
        (_) async => Resource<List<BundleResponseModel>>.success(
          <BundleResponseModel>[_plan("FR1", 1.4)],
          message: null,
        ),
      );
      when(
        locator<ApiPromotionRepository>().validatePromoCode(
          promoCode: "FREE",
          bundleCode: "FR1",
        ),
      ).thenAnswer(
        (_) async => Resource<BundleResponseModel?>.success(
          _plan("FR1", 0),
          message: "Applied",
        ),
      );
      when(
        locator<BottomSheetService>().showCustomSheet(
          enableDrag: false,
          isScrollControlled: true,
          variant: anyNamed("variant"),
        ),
      ).thenAnswer(
        (_) async => SheetResponse<EmptyBottomSheetResponse>(confirmed: true),
      );
      when(locator<AppConfigurationService>().getPaymentTypes)
          .thenReturn(<PaymentType>[PaymentType.card]);
      final MockApiUserRepository user =
          locator<ApiUserRepository>() as MockApiUserRepository;
      when(user.getBundleExists(code: "FR1")).thenAnswer(
        (_) async => Resource<BundleExistsResponse?>.success(
          BundleExistsResponse(exists: false),
          message: null,
        ),
      );
      when(locator<LocalStorageService>().getString(LocalStorageKeys.utm))
          .thenReturn("");
      when(locator<LocalStorageService>().remove(LocalStorageKeys.referralCode))
          .thenAnswer((_) async => true);
      when(
        user.assignBundle(
          bundleCode: "FR1",
          promoCode: "FREE",
          referralCode: "",
          affiliateCode: "",
          paymentType: "Card",
          relatedSearch: anyNamed("relatedSearch"),
        ),
      ).thenAnswer(
        (_) async => Resource<BundleAssignResponseModel?>.success(
          BundleAssignResponseModel(
            orderId: "test-order",
            paymentStatus: "COMPLETED",
          ),
          message: null,
        ),
      );

      if (retry) {
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      }
      await openCheckout(tester);
      expect(find.text("Remove code"), findsNothing);
      await tap(tester, "Apply Promo or Referral Code");
      await tester.enterText(find.byType(TextFormField), "free");
      await tester.pumpAndSettle();
      await tap(tester, "Apply code");
      expect(find.text("Remove code"), findsNothing);
      await tap(tester, "See eligible countries");
      if (!retry) {
        when(
          locator<ApiBundlesRepository>().getBundlesByCountries(
            countryCodes: "tag-be",
            promoCandidates: true,
          ),
        ).thenAnswer(
          (_) async => Resource<List<BundleResponseModel>>.success(
            <BundleResponseModel>[],
            message: null,
          ),
        );
        await tap(tester, "Belgium");
        expect(find.text(LocaleKeys.promoCodeView_noPlan.tr()), findsOneWidget);
        expect(
          find.text(LocaleKeys.promoCodeView_planError.tr()),
          findsNothing,
        );
      }
      await tap(tester, "France");
      expect(find.text("0.00 EUR - Buy Now"), findsOneWidget);
      if (retry) {
        await tap(tester, "Remove code");
        expect(find.text("1.40 EUR - Buy Now"), findsOneWidget);
        await tester.enterText(find.byType(TextFormField), "free");
        await tester.pumpAndSettle();
        await tap(tester, "Apply code");
      }
      await tap(tester, "0.00 EUR - Buy Now");
      verifyNever(user.getBundleExists(code: anyNamed("code")));
      await tap(tester, LocaleKeys.bundleDetails_immediateSupplyConsent.tr());
      // A newer partner link must survive completion of this order.
      when(
        locator<LocalStorageService>().getString(LocalStorageKeys.referralCode),
      ).thenReturn("NEW");
      await tap(tester, "0.00 EUR - Buy Now");
      verifyNever(
        locator<LocalStorageService>().remove(LocalStorageKeys.referralCode),
      );
      final RelatedSearchRequestModel search = verify(
        user.assignBundle(
          bundleCode: "FR1",
          promoCode: "FREE",
          referralCode: "",
          affiliateCode: "",
          paymentType: "Card",
          relatedSearch: captureAnyNamed("relatedSearch"),
        ),
      ).captured.single as RelatedSearchRequestModel;
      expect(search.region, isNull);
      expect(search.countries?.single.isoCode, "FRA");
      expect(search.countries?.single.countryName, "France");
    });
  }
}
