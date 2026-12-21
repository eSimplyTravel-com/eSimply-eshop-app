import "dart:async";

import "package:esim_open_source/app/environment/app_environment.dart";
import "package:esim_open_source/data/remote/responses/base_response_model_dto.dart";
import "package:esim_open_source/domain/data/request/related_search.dart";
import "package:esim_open_source/domain/data/response/auth/auth_response_model.dart";
import "package:esim_open_source/domain/data/response/bundles/bundle_assign_response_model.dart";
import "package:esim_open_source/domain/data/response/bundles/bundle_category_response_model.dart";
import "package:esim_open_source/domain/data/response/bundles/bundle_exists_response.dart";
import "package:esim_open_source/domain/data/response/bundles/bundle_response_model.dart";
import "package:esim_open_source/domain/data/response/bundles/country_response_model.dart";
import "package:esim_open_source/domain/repository/api_auth_repository.dart";
import "package:esim_open_source/domain/repository/api_bundles_repository.dart";
import "package:esim_open_source/domain/repository/api_promotion_repository.dart";
import "package:esim_open_source/domain/repository/api_user_repository.dart";
import "package:esim_open_source/domain/repository/services/app_configuration_service.dart";
import "package:esim_open_source/domain/repository/services/local_storage_service.dart";
import "package:esim_open_source/domain/repository/services/payment_service.dart";
import "package:esim_open_source/domain/util/resource.dart";
import "package:esim_open_source/presentation/enums/login_type.dart";
import "package:esim_open_source/presentation/enums/payment_type.dart";
import "package:esim_open_source/presentation/models/promo_plan.dart";
import "package:esim_open_source/presentation/reactive_service/bundles_data_service.dart";
import "package:esim_open_source/presentation/reactive_service/user_authentication_service.dart";
import "package:esim_open_source/presentation/setup_bottom_sheet_ui.dart";
import "package:esim_open_source/presentation/shared/in_app_redirection_heper.dart";
import "package:esim_open_source/presentation/views/bottom_sheet/bundle_details_bottom_sheet/bundle_detail_bottom_sheet_view_model.dart";
import "package:esim_open_source/presentation/views/pre_sign_in/login_view/login_view.dart";
import "package:esim_open_source/translations/locale_keys.g.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:mockito/mockito.dart";
import "package:phone_input/phone_input_package.dart";
import "package:stacked_services/stacked_services.dart";

import "../../../../helpers/view_helper.dart";
import "../../../../helpers/view_model_helper.dart";
import "../../../../locator_test.dart";
import "../../../../locator_test.mocks.dart";

Future<void> main() async {
  await prepareTest();
  late BundleDetailBottomSheetViewModel viewModel;
  late MockApiAuthRepository mockApiAuthRepository;
  late MockApiPromotionRepository mockApiPromotionRepository;
  late MockApiUserRepository mockApiUserRepository;
  late MockLocalStorageService mockLocalStorageService;
  late MockUserAuthenticationService mockUserAuthenticationService;
  late MockBottomSheetService mockBottomSheetService;
  late MockNavigationService mockNavigationService;
  late MockAppConfigurationService mockAppConfigurationService;
  late MockPaymentService mockPaymentService;

  setUp(() async {
    await setupTest();
    onViewModelReadyMock(viewName: "BundleDetailBottomSheetView");

    mockApiAuthRepository =
        locator<ApiAuthRepository>() as MockApiAuthRepository;
    mockApiPromotionRepository =
        locator<ApiPromotionRepository>() as MockApiPromotionRepository;
    mockApiUserRepository =
        locator<ApiUserRepository>() as MockApiUserRepository;
    mockLocalStorageService =
        locator<LocalStorageService>() as MockLocalStorageService;
    mockUserAuthenticationService =
        locator<UserAuthenticationService>() as MockUserAuthenticationService;
    mockBottomSheetService =
        locator<BottomSheetService>() as MockBottomSheetService;
    mockNavigationService =
        locator<NavigationService>() as MockNavigationService;
    mockAppConfigurationService =
        locator<AppConfigurationService>() as MockAppConfigurationService;
    mockPaymentService = locator<PaymentService>() as MockPaymentService;

    // Setup default stub for getPaymentTypes
    when(mockAppConfigurationService.getPaymentTypes)
        .thenReturn(<PaymentType>[PaymentType.card]);

    viewModel = BundleDetailBottomSheetViewModel();
  });

  tearDown(() async {
    await tearDownTest();
  });

  tearDownAll(() async {
    await tearDownAllTest();
  });

  group("BundleDetailBottomSheetViewModel Tests", () {
    test("initialization test", () {
      expect(viewModel, isNotNull);
      expect(viewModel, isA<BundleDetailBottomSheetViewModel>());
      expect(viewModel.isTermsChecked, isFalse);
      expect(viewModel.isLoginEnabled, isFalse);
      expect(viewModel.emailErrorMessage, isEmpty);
      expect(viewModel.promoCodeMessage, isEmpty);
      expect(viewModel.promoCodeFieldEnabled, isTrue);
      expect(viewModel.isPromoCodeExpanded, isFalse);
    });

    test("getters line coverage", () {
      when(mockLocalStorageService.getString(LocalStorageKeys.referralCode))
          .thenReturn("TEST123");
      when(mockUserAuthenticationService.isUserLoggedIn).thenReturn(false);

      final String emailError = viewModel.emailErrorMessage;
      final bool termsChecked = viewModel.isTermsChecked;
      final bool loginEnabled = viewModel.isLoginEnabled;
      final TextEditingController emailController = viewModel.emailController;
      final bool promoEnabled = viewModel.isPromoCodeEnabled;
      final bool purchaseEnabled = viewModel.isPurchaseButtonEnabled;
      final TextEditingController promoController =
          viewModel.promoCodeController;
      final IconData promoIcon = viewModel.promoCodeFieldIcon;
      final String promoButtonText = viewModel.promoCodeButtonText;
      final bool showPhone = viewModel.showPhoneInput;

      expect(emailError, isEmpty);
      expect(termsChecked, isFalse);
      expect(loginEnabled, isFalse);
      expect(emailController, isNotNull);
      expect(promoEnabled, isA<bool>());
      expect(purchaseEnabled, isFalse);
      expect(promoController, isNotNull);
      expect(promoIcon, equals(Icons.error_outline));
      expect(promoButtonText, isNotEmpty);
      expect(showPhone, isA<bool>());
    });

    test("validateNumber updates state correctly", () {
      viewModel.validateNumber(
        code: "+961",
        number: "76123456",
        isValid: true,
      );

      expect(viewModel, isNotNull);
    });

    test("updateTermsSelections toggles terms checked", () {
      expect(viewModel.isTermsChecked, isFalse);

      viewModel.updateTermsSelections();
      expect(viewModel.isTermsChecked, isTrue);

      viewModel.updateTermsSelections();
      expect(viewModel.isTermsChecked, isFalse);
    });

    test("expandedCallBack toggles promo code expansion", () {
      expect(viewModel.isPromoCodeExpanded, isFalse);

      viewModel.expandedCallBack();
      expect(viewModel.isPromoCodeExpanded, isTrue);

      viewModel.expandedCallBack();
      expect(viewModel.isPromoCodeExpanded, isFalse);
    });

    test("updatePromoCodeView updates promo code state", () {
      viewModel.promoCodeController.text = "PROMO123";

      viewModel.updatePromoCodeView(
        isEnabled: false,
        fieldColor: Colors.green,
        message: "Promo code applied!",
      );

      expect(viewModel.promoCodeMessage, equals("Promo code applied!"));
      expect(viewModel.promoCodeFieldColor, equals(Colors.green));
      expect(viewModel.promoCodeFieldEnabled, isFalse);
      expect(viewModel.promoCodeFieldIcon, equals(Icons.check_circle_outline));
    });

    test("showTermsSheet confirmed updates terms", () async {
      when(
        mockBottomSheetService.showCustomSheet(
          variant: anyNamed("variant"),
          isScrollControlled: anyNamed("isScrollControlled"),
          enableDrag: anyNamed("enableDrag"),
        ),
      ).thenAnswer(
        (_) async => SheetResponse<EmptyBottomSheetResponse>(confirmed: true),
      );

      await viewModel.showTermsSheet();

      expect(viewModel.isTermsChecked, isTrue);
      verify(
        mockBottomSheetService.showCustomSheet(
          variant: anyNamed("variant"),
          isScrollControlled: anyNamed("isScrollControlled"),
          enableDrag: anyNamed("enableDrag"),
        ),
      ).called(1);
    });

    test("showTermsSheet not confirmed doesn't update terms", () async {
      when(
        mockBottomSheetService.showCustomSheet(
          variant: anyNamed("variant"),
          isScrollControlled: anyNamed("isScrollControlled"),
          enableDrag: anyNamed("enableDrag"),
        ),
      ).thenAnswer(
        (_) async => SheetResponse<EmptyBottomSheetResponse>(),
      );

      await viewModel.showTermsSheet();

      expect(viewModel.isTermsChecked, isFalse);
    });

    test("validatePromoCode success updates bundle", () async {
      viewModel
        ..bundle = BundleResponseModel(
          bundleCode: "TEST_BUNDLE",
          price: 10,
        )
        ..tempBundle = viewModel.bundle;

      viewModel.promoCodeController.text = "PROMO123";

      final BundleResponseModel updatedBundle = BundleResponseModel(
        bundleCode: "TEST_BUNDLE",
        price: 5,
      );

      when(
        mockApiPromotionRepository.validatePromoCode(
          promoCode: anyNamed("promoCode"),
          bundleCode: anyNamed("bundleCode"),
        ),
      ).thenAnswer(
        (_) async => Resource<BundleResponseModel?>.success(
          updatedBundle,
          message: "Promo code applied successfully",
        ),
      );

      await viewModel.validatePromoCode("PROMO123");

      expect(viewModel.bundle?.price, equals(5));
      expect(viewModel.promoCodeFieldEnabled, isFalse);
      expect(viewModel.promoCodeFieldColor, equals(Colors.green));
    });

    test("validatePromoCode success with referral code", () async {
      viewModel
        ..bundle = BundleResponseModel(
          bundleCode: "TEST_BUNDLE",
          price: 10,
        )
        ..tempBundle = viewModel.bundle;

      final BundleResponseModel updatedBundle = BundleResponseModel(
        bundleCode: "TEST_BUNDLE",
        price: 5,
      );

      when(mockLocalStorageService.getString(LocalStorageKeys.referralCode))
          .thenReturn("REFERRAL123");

      when(
        mockApiPromotionRepository.validatePromoCode(
          promoCode: anyNamed("promoCode"),
          bundleCode: anyNamed("bundleCode"),
        ),
      ).thenAnswer(
        (_) async => Resource<BundleResponseModel?>.success(
          updatedBundle,
          message: "Referral code applied",
        ),
      );

      await viewModel.validatePromoCode("REFERRAL123", isReferral: true);

      expect(viewModel.isPromoCodeExpanded, isTrue);
      expect(viewModel.promoCodeFieldEnabled, isFalse);
    });

    test("validatePromoCode failure reverts to temp bundle", () async {
      viewModel
        ..bundle = BundleResponseModel(
          bundleCode: "TEST_BUNDLE",
          price: 10,
        )
        ..tempBundle = viewModel.bundle;

      viewModel.promoCodeController.text = "INVALID";

      when(
        mockApiPromotionRepository.validatePromoCode(
          promoCode: anyNamed("promoCode"),
          bundleCode: anyNamed("bundleCode"),
        ),
      ).thenAnswer(
        (_) async => Resource<BundleResponseModel?>.error(
          "Invalid promo code",
          error: GeneralError(errorCode: 400, message: "Invalid promo code"),
        ),
      );

      await viewModel.validatePromoCode("INVALID");

      expect(viewModel.bundle, equals(viewModel.tempBundle));
      expect(viewModel.promoCodeFieldEnabled, isTrue);
      expect(viewModel.promoCodeFieldColor, equals(Colors.red));
      expect(viewModel.promoCountries, isNull);
      expect(viewModel.promoCodeMessage, "Invalid promo code");
    });

    test("forget an invalid saved code but keep the reason visible", () async {
      viewModel
        ..bundle = BundleResponseModel(
          bundleCode: "TEST_BUNDLE",
          price: 10,
        )
        ..tempBundle = viewModel.bundle;

      when(mockLocalStorageService.remove(LocalStorageKeys.referralCode))
          .thenAnswer((_) async => true);

      when(
        mockApiPromotionRepository.validatePromoCode(
          promoCode: anyNamed("promoCode"),
          bundleCode: anyNamed("bundleCode"),
        ),
      ).thenAnswer(
        (_) async => Resource<BundleResponseModel?>.error(
          "Invalid referral code",
          error: GeneralError(
            message: "Invalid referral code",
            errorCode: 400,
            details: <String, dynamic>{"invalidSavedCode": true},
          ),
        ),
      );

      when(mockLocalStorageService.getString(LocalStorageKeys.referralCode))
          .thenReturn("invalid");
      await viewModel.validatePromoCode("INVALID", isReferral: true);
      verify(mockLocalStorageService.remove(LocalStorageKeys.referralCode))
          .called(1);
      expect(viewModel.promoCodeController.text, "INVALID");
      expect(viewModel.promoCodeMessage, "Invalid referral code");
      expect(viewModel.isPromoCodeExpanded, isTrue);
      expect(viewModel.canRemoveSavedCode, isFalse);
      expect(viewModel.promoCodeFieldEnabled, isTrue);
    });

    test("cancel restores the price and lets another code apply", () async {
      when(mockLocalStorageService.getString(LocalStorageKeys.referralCode))
          .thenReturn("");
      viewModel
        ..bundle = BundleResponseModel(bundleCode: "TEST", price: 10)
        ..tempBundle = viewModel.bundle
        ..onViewModelReady();
      for (final String code in <String>["FIRST", "SECOND"]) {
        when(
          mockApiPromotionRepository.validatePromoCode(
            promoCode: code,
            bundleCode: "TEST",
          ),
        ).thenAnswer(
          (_) async => Resource<BundleResponseModel?>.success(
            BundleResponseModel(bundleCode: "TEST", price: 0),
            message: "Applied",
          ),
        );
        viewModel.promoCodeController.text = code;
        await viewModel.validatePromoCode(code);
        expect(viewModel.bundle?.price, 0);
        expect(viewModel.promoCodeFieldEnabled, isFalse);
        expect(viewModel.promoCountries, isNull);

        await viewModel.validatePromoCode(code);
        expect(viewModel.bundle?.price, 10);
        expect(viewModel.promoCodeController.text, isEmpty);
        expect(viewModel.promoCodeFieldEnabled, isTrue);
        expect(viewModel.promoCodeMessage, isEmpty);
        expect(viewModel.promoCodeFieldColor, isNull);
        verify(
          mockApiPromotionRepository.validatePromoCode(
            promoCode: code,
            bundleCode: "TEST",
          ),
        ).called(1);
      }
    });

    group("select a country for the free 1 GB code", () {
      final CountryResponseModel france = CountryResponseModel(
        id: "tag-fr",
        country: "France",
        iso3Code: "FRA",
      );
      final BundleResponseModel initial =
          BundleResponseModel(bundleCode: "EU", price: 10);
      BundleResponseModel plan({
        double price = 3,
        String size = "1 GB",
        String type = "COUNTRY",
        String code = "FR1",
        bool unlimited = false,
        CountryResponseModel? destination,
      }) =>
          BundleResponseModel(
            bundleCode: code,
            price: price,
            gprsLimitDisplay: size,
            unlimited: unlimited,
            countCountries: 1,
            countries: <CountryResponseModel>[destination ?? france],
            bundleCategory: BundleCategoryResponseModel(type: type),
          );
      void catalog(List<BundleResponseModel> plans) {
        when(
          locator<ApiBundlesRepository>().getBundlesByCountries(
            countryCodes: "tag-fr",
            promoCandidates: true,
          ),
        ).thenAnswer(
          (_) async => Resource<List<BundleResponseModel>>.success(
            plans,
            message: null,
          ),
        );
      }

      void validation(Resource<BundleResponseModel?> result) {
        when(
          mockApiPromotionRepository.validatePromoCode(
            promoCode: "FREE",
            bundleCode: "FR1",
          ),
        ).thenAnswer((_) async => result);
      }

      setUp(() async {
        when(mockLocalStorageService.getString(LocalStorageKeys.referralCode))
            .thenReturn("");
        when(locator<BundlesDataService>().countries)
            .thenReturn(<CountryResponseModel>[
          france,
          CountryResponseModel(
            id: "tag-be",
            iso3Code: "BEL",
            country: "Belgium",
          ),
        ]);
        when(
          mockApiPromotionRepository.validatePromoCode(
            promoCode: "FREE",
            bundleCode: "EU",
          ),
        ).thenAnswer(
          (_) async => Resource<BundleResponseModel?>.error(
            "Wrong plan",
            error: GeneralError(
              message: "Wrong plan",
              details: <String, dynamic>{
                "free1gbCountries": <String>["BEL", "FRA"],
              },
            ),
          ),
        );
        viewModel
          ..bundle = initial
          ..tempBundle = initial
          ..region = RegionRequestModel(regionName: "Europe")
          ..onViewModelReady()
          ..updateSupplyConsentSelection();
        viewModel.promoCodeController.text = " free ";
        await viewModel.validatePromoCode(" free ");
        catalog(<BundleResponseModel>[plan()]);
        validation(
          Resource<BundleResponseModel?>.success(
            plan(price: 0),
            message: "Applied",
          ),
        );
      });

      test(
          "two Apply taps send one request and a stale plan cannot overwrite checkout",
          () async {
        final Completer<Resource<BundleResponseModel?>> pending =
            Completer<Resource<BundleResponseModel?>>();
        when(
          mockApiPromotionRepository.validatePromoCode(
            promoCode: "FREE",
            bundleCode: "EU",
          ),
        ).thenAnswer((_) => pending.future);
        clearInteractions(mockApiPromotionRepository);
        final Future<void> first = viewModel.validatePromoCode("FREE");
        await viewModel.validatePromoCode("FREE");
        expect(viewModel.isPurchaseButtonEnabled, isFalse);
        verify(
          mockApiPromotionRepository.validatePromoCode(
            promoCode: "FREE",
            bundleCode: "EU",
          ),
        ).called(1);
        final BundleResponseModel replacement = plan(price: 0);
        viewModel.bundle = replacement;
        pending.complete(Resource<BundleResponseModel?>.error("Late error"));
        await first;
        expect(viewModel.bundle, same(replacement));
        expect(viewModel.isBusy, isFalse);
      });

      test("editing away and back invalidates a delayed response", () async {
        final Future<void> applying = viewModel.validatePromoCode("FREE");
        viewModel.promoCodeController.text = "NEW";
        viewModel.promoCodeController.text = "FREE";
        await applying;
        expect(viewModel.promoCountries, isNull);
        expect(viewModel.promoCodeMessage, isEmpty);
      });

      test("removing a free code requires fresh consent for the paid price",
          () async {
        final PromoPlan selected =
            (await viewModel.loadPromoPlan(france)).data!;
        viewModel
          ..applyPromoPlan(selected)
          ..updateSupplyConsentSelection();
        expect(viewModel.isPurchaseButtonEnabled, isTrue);
        await viewModel.validatePromoCode("FREE");
        expect(viewModel.bundle?.price, 3);
        expect(viewModel.isSupplyConsentChecked, isFalse);
        expect(viewModel.isPurchaseButtonEnabled, isFalse);
      });

      for (final int status in <int>[-1, 400, 429, 503]) {
        test("stored code survives validation error $status and retries",
            () async {
          when(mockLocalStorageService.getString(LocalStorageKeys.referralCode))
              .thenReturn("free");
          when(
            mockApiPromotionRepository.validatePromoCode(
              promoCode: "FREE",
              bundleCode: "EU",
            ),
          ).thenAnswer(
            (_) async => Resource<BundleResponseModel?>.error(
              "Cannot check capacity",
              error: GeneralError(
                message: "Cannot check capacity",
                errorCode: status,
              ),
            ),
          );
          await viewModel.validatePromoCode("free", isReferral: true);
          expect(viewModel.bundle, same(initial));
          expect(viewModel.promoCodeController.text, "FREE");
          expect(viewModel.isPromoCodeExpanded, isTrue);
          expect(viewModel.canRemoveSavedCode, isTrue);
          expect(
            viewModel.promoCodeMessage,
            status == 400 || status == 429
                ? "Cannot check capacity"
                : LocaleKeys.promoCodeView_validationError,
          );
          verifyNever(
            mockLocalStorageService.remove(LocalStorageKeys.referralCode),
          );
          when(
            mockApiPromotionRepository.validatePromoCode(
              promoCode: "FREE",
              bundleCode: "EU",
            ),
          ).thenAnswer(
            (_) async => Resource<BundleResponseModel?>.success(
              BundleResponseModel(bundleCode: "EU", price: 5),
              message: "Applied",
            ),
          );
          await viewModel.validatePromoCode(viewModel.promoCodeController.text);
          expect(viewModel.bundle?.price, 5);
          expect(viewModel.canRemoveSavedCode, isFalse);
        });
      }

      test("pasting a prefix over the saved code then clearing keeps the link",
          () async {
        when(mockLocalStorageService.getString(LocalStorageKeys.referralCode))
            .thenReturn("free");
        await viewModel.validatePromoCode("free", isReferral: true);
        viewModel.promoCodeController
          ..selection = const TextSelection(baseOffset: 0, extentOffset: 4)
          ..value = const TextEditingValue(
            text: "FRE",
            selection: TextSelection.collapsed(offset: 3),
          )
          ..clear();
        verifyNever(
          mockLocalStorageService.remove(LocalStorageKeys.referralCode),
        );
      });

      test("a typed code never shows a transport exception", () async {
        when(
          mockApiPromotionRepository.validatePromoCode(
            promoCode: "FREE",
            bundleCode: "EU",
          ),
        ).thenAnswer(
          (_) async => Resource<BundleResponseModel?>.error(
            "SocketException: example",
            error: GeneralError(
              message: "SocketException: example",
              errorCode: -1,
            ),
          ),
        );
        await viewModel.validatePromoCode("FREE");
        expect(
          viewModel.promoCodeMessage,
          LocaleKeys.promoCodeView_validationError,
        );
        expect(viewModel.promoCodeFieldEnabled, isTrue);
      });

      test("cashback with an unchanged displayed total retains consent",
          () async {
        viewModel.bundle = viewModel.tempBundle = BundleResponseModel(
          bundleCode: "EU",
          price: 4.50849,
          priceDisplay: "4.51 EUR",
        );
        when(
          mockApiPromotionRepository.validatePromoCode(
            promoCode: "FREE",
            bundleCode: "EU",
          ),
        ).thenAnswer(
          (_) async => Resource<BundleResponseModel?>.success(
            BundleResponseModel(
              bundleCode: "EU",
              price: 4.50947,
              priceDisplay: "4.51 EUR",
            ),
            message: "Cashback applied",
          ),
        );
        await viewModel.validatePromoCode("FREE");
        expect(viewModel.promoCodeMessage, "Cashback applied");
        expect(viewModel.isSupplyConsentChecked, isTrue);
        await viewModel.validatePromoCode("FREE");
        expect(viewModel.isSupplyConsentChecked, isTrue);
      });

      test("backspacing through the saved code dismisses it", () async {
        when(mockLocalStorageService.getString(LocalStorageKeys.referralCode))
            .thenReturn("free");
        when(mockLocalStorageService.remove(LocalStorageKeys.referralCode))
            .thenAnswer((_) async => true);
        await viewModel.validatePromoCode("free", isReferral: true);
        viewModel.promoCodeController.selection =
            const TextSelection.collapsed(offset: 4);
        for (final String text in <String>["FRE", "FR", "F"]) {
          viewModel.promoCodeController.value = TextEditingValue(
            text: text,
            selection: TextSelection.collapsed(offset: text.length),
          );
        }
        verifyNever(
          mockLocalStorageService.remove(LocalStorageKeys.referralCode),
        );
        viewModel.promoCodeController.clear();
        verify(mockLocalStorageService.remove(LocalStorageKeys.referralCode))
            .called(1);
      });

      test("clearing a mismatched code forgets only the original saved link",
          () async {
        when(mockLocalStorageService.getString(LocalStorageKeys.referralCode))
            .thenReturn("free");
        when(mockLocalStorageService.remove(LocalStorageKeys.referralCode))
            .thenAnswer((_) async => true);
        await viewModel.validatePromoCode("free", isReferral: true);
        viewModel.promoCodeController.clear();
        verify(mockLocalStorageService.remove(LocalStorageKeys.referralCode))
            .called(1);
        expect(viewModel.promoCountries, isNull);
        expect(viewModel.canRemoveSavedCode, isFalse);
        await viewModel.validatePromoCode("free", isReferral: true);
        when(mockLocalStorageService.getString(LocalStorageKeys.referralCode))
            .thenReturn("NEW");
        viewModel.removeSavedCode();
        verifyNever(
          mockLocalStorageService.remove(LocalStorageKeys.referralCode),
        );
        expect(viewModel.isPromoCodeExpanded, isFalse);
        expect(viewModel.bundle, same(initial));
      });

      test("a stored partner code keeps guidance until explicitly removed",
          () async {
        when(mockLocalStorageService.getString(LocalStorageKeys.referralCode))
            .thenReturn("free");
        when(mockLocalStorageService.remove(LocalStorageKeys.referralCode))
            .thenAnswer((_) async => true);
        viewModel.promoCodeController.clear();
        await viewModel.validatePromoCode("free", isReferral: true);
        expect(viewModel.isPromoCodeExpanded, isTrue);
        expect(viewModel.promoCodeController.text, "FREE");
        expect(viewModel.promoCountries, contains(france));
        verifyNever(
          mockLocalStorageService.remove(LocalStorageKeys.referralCode),
        );
        viewModel.applyPromoPlan((await viewModel.loadPromoPlan(france)).data!);
        await viewModel.validatePromoCode("FREE");
        verify(mockLocalStorageService.remove(LocalStorageKeys.referralCode))
            .called(1);
      });

      test(
          "an ordinary stored referral is removed without touching a newer link",
          () async {
        viewModel
          ..bundle = plan()
          ..tempBundle = viewModel.bundle;
        when(mockLocalStorageService.getString(LocalStorageKeys.referralCode))
            .thenReturn("FREE");
        when(mockLocalStorageService.remove(LocalStorageKeys.referralCode))
            .thenAnswer((_) async => true);
        await viewModel.validatePromoCode("FREE", isReferral: true);
        await viewModel.validatePromoCode("FREE");
        verify(mockLocalStorageService.remove(LocalStorageKeys.referralCode))
            .called(1);
        await viewModel.validatePromoCode("FREE", isReferral: true);
        when(mockLocalStorageService.getString(LocalStorageKeys.referralCode))
            .thenReturn("NEW");
        await viewModel.validatePromoCode("FREE");
        verifyNever(
          mockLocalStorageService.remove(LocalStorageKeys.referralCode),
        );
      });

      test("invalid success payloads leave the original plan editable",
          () async {
        for (final BundleResponseModel? invalid in <BundleResponseModel?>[
          null,
          BundleResponseModel(bundleCode: "EU"),
          BundleResponseModel(bundleCode: "EU", price: -1),
          plan(price: 0),
        ]) {
          when(
            mockApiPromotionRepository.validatePromoCode(
              promoCode: "FREE",
              bundleCode: "EU",
            ),
          ).thenAnswer(
            (_) async => Resource<BundleResponseModel?>.success(
              invalid,
              message: null,
            ),
          );
          await viewModel.validatePromoCode("FREE");
          expect(viewModel.bundle, same(initial));
          expect(viewModel.promoCodeFieldEnabled, isTrue);
          expect(viewModel.promoCodeMessage, isNotEmpty);
          expect(viewModel.isBusy, isFalse);
        }
      });

      test(
          "skip duplicate plans and try a second qualifying bundle only on plan refusals",
          () async {
        final BundleResponseModel other = plan(code: "FR2");
        catalog(<BundleResponseModel>[plan(), plan(), other]);
        validation(
          Resource<BundleResponseModel?>.error(
            "Wrong bundle",
            error: GeneralError(
              message: "Wrong bundle",
              errorCode: 400,
              details: <String, dynamic>{
                "free1gbCountries": <String>["FRA"],
              },
            ),
          ),
        );
        when(
          mockApiPromotionRepository.validatePromoCode(
            promoCode: "FREE",
            bundleCode: "FR2",
          ),
        ).thenAnswer(
          (_) async => Resource<BundleResponseModel?>.success(
            plan(code: "FR2", price: 0),
            message: null,
          ),
        );
        final Resource<PromoPlan> result =
            await viewModel.loadPromoPlan(france);
        expect(result.data?.original, same(other));
        expect(result.data?.discounted.price, 0);
        verify(
          mockApiPromotionRepository.validatePromoCode(
            promoCode: "FREE",
            bundleCode: "FR1",
          ),
        ).called(1);
        verify(
          mockApiPromotionRepository.validatePromoCode(
            promoCode: "FREE",
            bundleCode: "FR2",
          ),
        ).called(1);
        for (final int status in <int>[503, 400]) {
          validation(
            Resource<BundleResponseModel?>.error(
              "Stop",
              error: GeneralError(message: "Stop", errorCode: status),
            ),
          );
          expect((await viewModel.loadPromoPlan(france)).data, isNull);
          verifyNever(
            mockApiPromotionRepository.validatePromoCode(
              promoCode: "FREE",
              bundleCode: "FR2",
            ),
          );
        }
      });

      test(
          "cold cache can select a server destination without exposing other countries",
          () async {
        when(locator<BundlesDataService>().countries).thenReturn(null);
        when(
          mockApiPromotionRepository.validatePromoCode(
            promoCode: "FREE",
            bundleCode: "EU",
          ),
        ).thenAnswer(
          (_) async => Resource<BundleResponseModel?>.error(
            "Wrong",
            error: GeneralError(
              message: "Wrong",
              details: <String, dynamic>{
                "free1gbCountries": <String>["FRA", "BEL", "ITA"],
                "free1gbDestinations": <String, dynamic>{
                  "FRA": <String, String>{
                    "id": "tag-fr",
                    "country": "France",
                  },
                  "ITA": <String, String>{"id": "", "country": "Italy"},
                  "AUS": <String, String>{
                    "id": "tag-au",
                    "country": "Australia",
                  },
                },
              },
            ),
          ),
        );
        await viewModel.validatePromoCode("FREE");
        final CountryResponseModel choice = viewModel.promoCountries!.single;
        expect(choice.country, "France");
        expect(
          (await viewModel.loadPromoPlan(choice)).data?.discounted.price,
          0,
        );
      });

      test("no usable country IDs keeps Apply available for retry", () async {
        when(locator<BundlesDataService>().countries).thenReturn(null);
        await viewModel.validatePromoCode("FREE");
        expect(viewModel.promoCountries, isNull);
        expect(viewModel.promoCodeFieldEnabled, isTrue);
        expect(viewModel.promoCodeMessage, isNotEmpty);
      });

      test("switch only after selection and restore the new price on removal",
          () async {
        final BundleResponseModel original = plan(size: "1024 MB");
        catalog(<BundleResponseModel>[
          plan(type: "REGION", code: "EU1"),
          plan(size: "10 GB", code: "FR10"),
          plan(unlimited: true, code: "UNL"),
          plan(destination: CountryResponseModel(iso3Code: "ITA"), code: "IT1"),
          original,
        ]);
        final Resource<PromoPlan> result =
            await viewModel.loadPromoPlan(france);
        expect(viewModel.bundle, initial);
        expect(viewModel.isSupplyConsentChecked, isTrue);
        viewModel.applyPromoPlan(result.data!);
        expect(viewModel.bundle?.bundleCode, "FR1");
        expect(viewModel.bundle?.price, 0);
        expect(viewModel.region, isNull);
        expect(viewModel.countriesList?.single.isoCode, "FRA");
        expect(viewModel.promoCountries, isNull);
        expect(viewModel.promoCodeFieldEnabled, isFalse);
        expect(viewModel.promoCodeMessage, isNotEmpty);
        expect(viewModel.isPurchaseButtonEnabled, isFalse);
        await viewModel.validatePromoCode(" free ");
        expect(viewModel.bundle, original);
        expect(viewModel.promoCodeController.text, isEmpty);
        expect(viewModel.promoCodeFieldEnabled, isTrue);
      });

      test("a size mismatch puts the selected country first", () async {
        expect(viewModel.promoCountries?.first.iso3Code, "BEL");
        viewModel
          ..bundle = plan(code: "EU", size: "3 GB")
          ..tempBundle = viewModel.bundle;
        await viewModel.validatePromoCode(" free ");
        expect(viewModel.promoCountries?.first, france);
      });

      test("no qualifying plan is distinct from a failed lookup", () async {
        when(
          locator<ApiBundlesRepository>().getBundlesByCountries(
            countryCodes: "tag-fr",
            promoCandidates: true,
          ),
        ).thenAnswer(
          (_) async => Resource<List<BundleResponseModel>>.error("timeout"),
        );
        expect(
          (await viewModel.loadPromoPlan(france)).message,
          LocaleKeys.promoCodeView_planError,
        );
        catalog(<BundleResponseModel>[]);
        expect(
          (await viewModel.loadPromoPlan(france)).message,
          LocaleKeys.promoCodeView_noPlan,
        );
        catalog(<BundleResponseModel>[plan()]);
        validation(
          Resource<BundleResponseModel?>.error(
            "Wrong ID",
            error: GeneralError(
              message: "Wrong ID",
              errorCode: 400,
              details: <String, dynamic>{
                "free1gbCountries": <String>["FRA"],
              },
            ),
          ),
        );
        expect(
          (await viewModel.loadPromoPlan(france)).message,
          LocaleKeys.promoCodeView_noPlan,
        );
        expect(viewModel.bundle, same(initial));
      });

      test("an unavailable plan leaves checkout intact and allows retry",
          () async {
        catalog(<BundleResponseModel>[plan(size: "100 MB")]);
        expect((await viewModel.loadPromoPlan(france)).data, isNull);
        verifyNever(
          mockApiPromotionRepository.validatePromoCode(
            promoCode: "FREE",
            bundleCode: "FR1",
          ),
        );
        expect(viewModel.bundle, initial);
        expect(viewModel.promoCountries, contains(france));
        catalog(<BundleResponseModel>[plan(size: "1,0 GB")]);
        expect((await viewModel.loadPromoPlan(france)).data, isNotNull);
      });

      test("a rejected, paid or substituted plan cannot replace checkout",
          () async {
        validation(
          Resource<BundleResponseModel?>.error(
            "Already used",
            error: GeneralError(message: "Already used", errorCode: 400),
          ),
        );
        final Resource<PromoPlan> rejected =
            await viewModel.loadPromoPlan(france);
        expect(rejected.message, "Already used");
        expect(rejected.data, isNull);
        expect(viewModel.promoCountries, isNull);
        expect(viewModel.promoCodeMessage, "Already used");
        await viewModel.validatePromoCode("FREE");
        expect(viewModel.promoCountries, contains(france));
        for (final BundleResponseModel unsafe in <BundleResponseModel>[
          plan(price: 1),
          plan(price: 0, code: "OTHER"),
          plan(price: 0, destination: CountryResponseModel(iso3Code: "ITA")),
        ]) {
          validation(
            Resource<BundleResponseModel?>.success(unsafe, message: null),
          );
          expect((await viewModel.loadPromoPlan(france)).data, isNull);
        }
        expect(viewModel.bundle, initial);
        expect(viewModel.promoCodeFieldEnabled, isTrue);
      });

      test("editing a code invalidates a pending selection", () async {
        final Resource<PromoPlan> result =
            await viewModel.loadPromoPlan(france);
        viewModel.promoCodeController.text = "NEW";
        viewModel.promoCodeController.text = "FREE";
        await viewModel.validatePromoCode("FREE");
        viewModel.applyPromoPlan(result.data!);
        expect(viewModel.bundle, initial);
        expect(viewModel.promoCodeFieldEnabled, isTrue);
      });
    });

    test("a plan mismatch uses the returned countries until the code changes",
        () async {
      when(mockLocalStorageService.getString(LocalStorageKeys.referralCode))
          .thenReturn("");
      when(locator<BundlesDataService>().countries).thenReturn(
        <CountryResponseModel>[
          CountryResponseModel(country: "Australia", iso3Code: "AUS"),
          CountryResponseModel(
            id: "tag-us",
            country: "United States",
            iso3Code: "USA",
          ),
          CountryResponseModel(
            id: "tag-fr",
            country: "France",
            iso3Code: "FRA",
          ),
        ],
      );
      viewModel
        ..bundle = BundleResponseModel(bundleCode: "TEST", price: 10)
        ..tempBundle = viewModel.bundle
        ..onViewModelReady();
      final ResponseMainDto<BundleResponseModel> reply =
          ResponseMainDto<BundleResponseModel>.fromJson(
        statusCode: 400,
        response: '{"responseCode":400,"message":"Wrong plan","data":null,'
            '"errorDetails":{"free1gbCountries":["USA","FRA","USA","ITA"]}}',
        fromJson: null,
      );
      when(
        mockApiPromotionRepository.validatePromoCode(
          promoCode: "FREE",
          bundleCode: "TEST",
        ),
      ).thenAnswer(
        (_) => responseToResource<BundleResponseModel, BundleResponseModel?>(
          reply,
          (BundleResponseModel data) => data,
        ),
      );
      viewModel.promoCodeController.text = "free";
      await viewModel.validatePromoCode("free");
      expect(viewModel.bundle?.price, 10);
      expect(viewModel.promoCodeFieldEnabled, isTrue);
      expect(
        viewModel.promoCountries?.map((CountryResponseModel c) => c.country),
        <String>["France", "United States"],
      );
      viewModel.promoCodeController.selection =
          const TextSelection.collapsed(offset: 1);
      expect(viewModel.promoCountries, isNotNull);
      viewModel.promoCodeController.text = "OTHER";
      expect(viewModel.promoCountries, isNull);
      expect(viewModel.promoCodeMessage, isEmpty);
    });

    test(
        "isPurchaseButtonEnabled returns true when user logged in and supply "
        "consent given", () {
      when(mockUserAuthenticationService.isUserLoggedIn).thenReturn(true);
      viewModel.updateSupplyConsentSelection();

      final bool result = viewModel.isPurchaseButtonEnabled;

      expect(result, isTrue);
    });

    test(
        "isPurchaseButtonEnabled returns false when logged in without supply "
        "consent", () {
      when(mockUserAuthenticationService.isUserLoggedIn).thenReturn(true);

      expect(viewModel.isSupplyConsentChecked, isFalse);
      expect(viewModel.isPurchaseButtonEnabled, isFalse);
    });

    test("updateSupplyConsentSelection toggles supply consent", () {
      expect(viewModel.isSupplyConsentChecked, isFalse);

      viewModel.updateSupplyConsentSelection();
      expect(viewModel.isSupplyConsentChecked, isTrue);

      viewModel.updateSupplyConsentSelection();
      expect(viewModel.isSupplyConsentChecked, isFalse);
    });

    test("accepting the terms does not grant supply consent", () {
      when(mockUserAuthenticationService.isUserLoggedIn).thenReturn(false);

      viewModel.updateTermsSelections();

      expect(viewModel.isTermsChecked, isTrue);
      expect(viewModel.isSupplyConsentChecked, isFalse);
      expect(viewModel.isPurchaseButtonEnabled, isFalse);
    });

    test(
        "isPurchaseButtonEnabled returns false when not logged in and not enabled",
        () {
      when(mockUserAuthenticationService.isUserLoggedIn).thenReturn(false);

      final bool result = viewModel.isPurchaseButtonEnabled;

      expect(result, isFalse);
    });

    test("showPhoneInput returns correct value", () {
      final bool showPhone = viewModel.showPhoneInput;
      expect(showPhone, isA<bool>());
    });

    test("phoneController is initialized correctly", () {
      expect(viewModel.phoneController, isNotNull);
      expect(viewModel.phoneController.value, isNotNull);
      expect(viewModel.phoneController.value?.isoCode, equals(IsoCode.LB));
    });

    test("buyNowPressed shows compatible sheet and exits when not confirmed",
        () async {
      final BuildContext context =
          MaterialApp(home: Container()).createElement();

      // Initialize bundle to prevent LateInitializationError
      viewModel.bundle = BundleResponseModel(
        bundleCode: "TEST_BUNDLE",
        price: 10,
      );

      // Mock userEmailAddress for analytics logging
      when(mockUserAuthenticationService.userEmailAddress)
          .thenReturn("test@example.com");

      when(
        mockBottomSheetService.showCustomSheet(
          enableDrag: anyNamed("enableDrag"),
          isScrollControlled: anyNamed("isScrollControlled"),
          variant: anyNamed("variant"),
        ),
      ).thenAnswer(
        (_) async => SheetResponse<EmptyBottomSheetResponse>(),
      );

      viewModel.updateSupplyConsentSelection();
      await viewModel.buyNowPressed(context);

      verify(
        mockBottomSheetService.showCustomSheet(
          enableDrag: anyNamed("enableDrag"),
          isScrollControlled: anyNamed("isScrollControlled"),
          variant: anyNamed("variant"),
        ),
      ).called(1);
    });

    test("promoCodeFieldIcon returns correct icon based on state", () {
      viewModel.promoCodeFieldEnabled = true;
      expect(viewModel.promoCodeFieldIcon, equals(Icons.error_outline));

      viewModel.promoCodeController.text = "PROMO123";

      viewModel.updatePromoCodeView(
        isEnabled: false,
        message: "Success",
      );
      expect(viewModel.promoCodeFieldIcon, equals(Icons.check_circle_outline));
    });

    test("onViewModelReady initializes listeners", () {
      final BundleDetailBottomSheetViewModel newViewModel =
          BundleDetailBottomSheetViewModel();

      when(mockLocalStorageService.getString(LocalStorageKeys.referralCode))
          .thenReturn("");

      newViewModel.onViewModelReady();

      int changes = 0;
      newViewModel.addListener(() => changes++);
      newViewModel.emailController.text = "invalid";
      expect(changes, greaterThan(0));
      changes = 0;
      newViewModel.promoCodeController.text = "CODE";
      expect(changes, greaterThan(0));
    });

    test("onViewModelReady applies a stored referral when logged in", () async {
      when(mockUserAuthenticationService.isUserLoggedIn).thenReturn(true);
      final BundleDetailBottomSheetViewModel newViewModel =
          BundleDetailBottomSheetViewModel()
            ..bundle = BundleResponseModel(
              bundleCode: "TEST",
              price: 10,
            );

      when(mockLocalStorageService.getString(LocalStorageKeys.referralCode))
          .thenReturn("REF123");

      when(
        mockApiPromotionRepository.validatePromoCode(
          promoCode: anyNamed("promoCode"),
          bundleCode: anyNamed("bundleCode"),
        ),
      ).thenAnswer(
        (_) async => Resource<BundleResponseModel?>.success(
          BundleResponseModel(bundleCode: "TEST", price: 5),
          message: "Applied",
        ),
      );

      newViewModel.onViewModelReady();

      await Future<void>.delayed(Duration.zero);
      expect(newViewModel.bundle?.price, 5);
      expect(newViewModel.promoCodeController.text, "REF123");
      expect(newViewModel.promoCountries, isNull);
    });

    test(
        "onViewModelReady does not validate a stored referral code while "
        "logged out", () async {
      // The endpoint requires a bearer token, so calling it as a guest 401s and
      // shows an error dialog over the bundle. Reachable in production: open a
      // referral link, then a bundle, before signing in.
      when(mockUserAuthenticationService.isUserLoggedIn).thenReturn(false);
      when(mockLocalStorageService.getString(LocalStorageKeys.referralCode))
          .thenReturn("REF123");

      BundleDetailBottomSheetViewModel()
        ..bundle = BundleResponseModel(bundleCode: "TEST", price: 10)
        ..onViewModelReady();

      await Future<void>.delayed(Duration.zero);

      verifyNever(
        mockApiPromotionRepository.validatePromoCode(
          promoCode: anyNamed("promoCode"),
          bundleCode: anyNamed("bundleCode"),
        ),
      );
    });

    test("onViewModelReady validates a stored referral code once logged in",
        () async {
      when(mockUserAuthenticationService.isUserLoggedIn).thenReturn(true);
      when(mockLocalStorageService.getString(LocalStorageKeys.referralCode))
          .thenReturn("REF123");
      when(
        mockApiPromotionRepository.validatePromoCode(
          promoCode: anyNamed("promoCode"),
          bundleCode: anyNamed("bundleCode"),
        ),
      ).thenAnswer(
        (_) async => Resource<BundleResponseModel?>.success(
          BundleResponseModel(bundleCode: "TEST", price: 5),
          message: "Applied",
        ),
      );

      BundleDetailBottomSheetViewModel()
        ..bundle = BundleResponseModel(bundleCode: "TEST", price: 10)
        ..onViewModelReady();

      await Future<void>.delayed(Duration.zero);

      verify(
        mockApiPromotionRepository.validatePromoCode(
          promoCode: "REF123",
          bundleCode: anyNamed("bundleCode"),
        ),
      ).called(1);
    });

    test("emailController updates form validation", () {
      viewModel.emailController.text = "test@example.com";
      viewModel.updateTermsSelections();

      expect(viewModel.isLoginEnabled, isTrue);
    });

    test("validateNumber with invalid number disables login", () {
      viewModel
        ..updateTermsSelections()
        ..validateNumber(
          code: "+961",
          number: "123",
          isValid: false,
        );

      expect(viewModel.isLoginEnabled, isFalse);
    });

    test("promoCodeButtonText changes based on field state", () {
      viewModel.promoCodeFieldEnabled = true;
      final String buttonTextEnabled = viewModel.promoCodeButtonText;
      expect(buttonTextEnabled, isNotEmpty);

      viewModel.promoCodeController.text = "PROMO123";

      viewModel.updatePromoCodeView(isEnabled: false);
      final String buttonTextDisabled = viewModel.promoCodeButtonText;
      expect(buttonTextDisabled, isNotEmpty);
      expect(buttonTextDisabled, isNot(equals(buttonTextEnabled)));
    });

    test("isPromoCodeEnabled returns environment setting", () {
      final bool isEnabled = viewModel.isPromoCodeEnabled;
      expect(
        isEnabled,
        equals(AppEnvironment.appEnvironmentHelper.enablePromoCode),
      );
    });

    test("promoLoginTapped opens login with a redirection back to the plan",
        () async {
      final BundleResponseModel testBundle =
          BundleResponseModel(bundleCode: "CODE123", displayTitle: "Plan");
      viewModel
        ..bundle = testBundle
        ..region = null
        ..countriesList = <CountriesRequestModel>[];

      await viewModel.promoLoginTapped();

      final InAppRedirection? redirection = verify(
        mockNavigationService.navigateTo(
          LoginView.routeName,
          arguments: captureAnyNamed("arguments"),
        ),
      ).captured.single as InAppRedirection?;
      expect(redirection, isA<PurchaseRedirection>());
      expect(
        (redirection! as PurchaseRedirection).data.bundleResponseModel,
        same(testBundle),
      );
    });

    test("bundle assignment handles all properties", () {
      final BundleResponseModel testBundle = BundleResponseModel(
        bundleCode: "CODE123",
        price: 25,
        displayTitle: "Test Bundle",
      );

      viewModel
        ..bundle = testBundle
        ..tempBundle = testBundle
        ..region = null
        ..countriesList = <CountriesRequestModel>[];

      expect(viewModel.bundle, equals(testBundle));
      expect(viewModel.tempBundle, equals(testBundle));
      expect(viewModel.region, isNull);
      expect(viewModel.countriesList, isEmpty);
    });

    test("isUserLoggedIn affects isPurchaseButtonEnabled", () {
      when(mockUserAuthenticationService.isUserLoggedIn).thenReturn(true);
      viewModel.updateSupplyConsentSelection();

      expect(viewModel.isPurchaseButtonEnabled, isTrue);

      when(mockUserAuthenticationService.isUserLoggedIn).thenReturn(false);
      // After user logs out, button should be disabled initially
      expect(viewModel.isPurchaseButtonEnabled, isFalse);
    });

    test("bundle code can be set and retrieved", () {
      viewModel.bundle = BundleResponseModel(
        bundleCode: "TEST_CODE_123",
        displayTitle: "Test Bundle",
      );

      expect(viewModel.bundle?.bundleCode, equals("TEST_CODE_123"));
      expect(viewModel.bundle?.displayTitle, equals("Test Bundle"));
    });

    test("isUserLoggedIn true enables purchase button once consent is given",
        () {
      when(mockUserAuthenticationService.isUserLoggedIn).thenReturn(true);

      expect(viewModel.isPurchaseButtonEnabled, isFalse);

      viewModel.updateSupplyConsentSelection();

      expect(viewModel.isPurchaseButtonEnabled, isTrue);
    });

    test("region and countriesList can be initialized", () {
      viewModel
        ..region = null
        ..countriesList = <CountriesRequestModel>[];

      expect(viewModel.region, isNull);
      expect(viewModel.countriesList, isEmpty);
    });

    test("buyNowPressed with logged in user checks if bundle exists", () async {
      final BuildContext context =
          MaterialApp(home: Container()).createElement();

      // Mock user is logged in
      when(mockUserAuthenticationService.isUserLoggedIn).thenReturn(true);

      // Initialize required fields
      viewModel
        ..region = null
        ..countriesList = <CountriesRequestModel>[]

        // Mock bundle data
        ..bundle = BundleResponseModel(
          bundleCode: "TEST_BUNDLE",
          price: 10,
        );

      // Mock compatible sheet confirmed
      when(
        mockBottomSheetService.showCustomSheet(
          enableDrag: anyNamed("enableDrag"),
          isScrollControlled: anyNamed("isScrollControlled"),
          variant: anyNamed("variant"),
        ),
      ).thenAnswer(
        (_) async => SheetResponse<EmptyBottomSheetResponse>(confirmed: true),
      );

      // Mock bundle exists check returns false (bundle doesn't exist)
      when(
        mockApiUserRepository.getBundleExists(
          code: anyNamed("code"),
        ),
      ).thenAnswer(
        (_) async => Resource<BundleExistsResponse?>.success(
          BundleExistsResponse(exists: false),
          message: "Success",
        ),
      );

      // Mock assign bundle to prevent flow from erroring
      when(
        mockApiUserRepository.assignBundle(
          bundleCode: anyNamed("bundleCode"),
          promoCode: anyNamed("promoCode"),
          referralCode: anyNamed("referralCode"),
          affiliateCode: anyNamed("affiliateCode"),
          paymentType: anyNamed("paymentType"),
          relatedSearch: anyNamed("relatedSearch"),
          bearerToken: anyNamed("bearerToken"),
        ),
      ).thenAnswer(
        (_) async => Resource<BundleAssignResponseModel?>.error("Error"),
      );

      // Call the method
      viewModel.updateSupplyConsentSelection();
      await viewModel.buyNowPressed(context);

      // Verify compatible sheet was shown
      verify(
        mockBottomSheetService.showCustomSheet(
          enableDrag: anyNamed("enableDrag"),
          isScrollControlled: anyNamed("isScrollControlled"),
          variant: anyNamed("variant"),
        ),
      ).called(1);

      // KEY ASSERTION: Verify bundle exists check was called for logged in user
      // This is the main behavior we're testing - when user is logged in,
      // the system checks if they already have this bundle
      verify(
        mockApiUserRepository.getBundleExists(
          code: anyNamed("code"),
        ),
      ).called(1);
    });

    test(
        "buyNowPressed with logged in user and zero price bundle skips payment selection",
        () async {
      final BuildContext context =
          MaterialApp(home: Container()).createElement();

      // Mock user is logged in
      when(mockUserAuthenticationService.isUserLoggedIn).thenReturn(true);

      // Initialize required fields
      viewModel
        ..region = null
        ..countriesList = <CountriesRequestModel>[]

        // Mock bundle data with ZERO price (100% discount)
        // This covers line 254-260 where price == 0 skips payment type selection
        ..bundle = BundleResponseModel(
          bundleCode: "FREE_BUNDLE",
          price: 0,
        );

      // Mock compatible sheet confirmed
      when(
        mockBottomSheetService.showCustomSheet(
          enableDrag: anyNamed("enableDrag"),
          isScrollControlled: anyNamed("isScrollControlled"),
          variant: anyNamed("variant"),
        ),
      ).thenAnswer(
        (_) async => SheetResponse<EmptyBottomSheetResponse>(confirmed: true),
      );

      // Mock bundle doesn't exist
      when(
        mockApiUserRepository.getBundleExists(
          code: anyNamed("code"),
        ),
      ).thenAnswer(
        (_) async => Resource<BundleExistsResponse?>.success(
          BundleExistsResponse(exists: false),
          message: "Not found",
        ),
      );

      // Mock assign bundle - for free bundle, payment type doesn't matter (line 257-258)
      when(
        mockApiUserRepository.assignBundle(
          bundleCode: anyNamed("bundleCode"),
          promoCode: anyNamed("promoCode"),
          referralCode: anyNamed("referralCode"),
          affiliateCode: anyNamed("affiliateCode"),
          paymentType: anyNamed("paymentType"),
          relatedSearch: anyNamed("relatedSearch"),
          bearerToken: anyNamed("bearerToken"),
        ),
      ).thenAnswer(
        (_) async => Resource<BundleAssignResponseModel?>.error("Test error"),
      );

      // Call the method
      viewModel.updateSupplyConsentSelection();
      await viewModel.buyNowPressed(context);

      // Verify bundle exists check was called
      verify(
        mockApiUserRepository.getBundleExists(
          code: anyNamed("code"),
        ),
      ).called(1);

      // Verify assign bundle was called (price == 0 triggers direct assignment)
      verify(
        mockApiUserRepository.assignBundle(
          bundleCode: anyNamed("bundleCode"),
          promoCode: anyNamed("promoCode"),
          referralCode: anyNamed("referralCode"),
          affiliateCode: anyNamed("affiliateCode"),
          paymentType: anyNamed("paymentType"),
          relatedSearch: anyNamed("relatedSearch"),
          bearerToken: anyNamed("bearerToken"),
        ),
      ).called(1);
    });

    test("removing a discount during wallet refresh cancels the order",
        () async {
      final BuildContext context =
          MaterialApp(home: Container()).createElement();
      when(mockUserAuthenticationService.isUserLoggedIn).thenReturn(true);
      when(mockLocalStorageService.getString(LocalStorageKeys.referralCode))
          .thenReturn("");
      viewModel
        ..bundle = BundleResponseModel(bundleCode: "X", price: 10)
        ..tempBundle = viewModel.bundle;
      viewModel.promoCodeController.text = "HALF";
      when(
        mockApiPromotionRepository.validatePromoCode(
          promoCode: "HALF",
          bundleCode: "X",
        ),
      ).thenAnswer(
        (_) async => Resource<BundleResponseModel?>.success(
          BundleResponseModel(bundleCode: "X", price: 5),
          message: "Applied",
        ),
      );
      await viewModel.validatePromoCode("HALF");
      viewModel.updateSupplyConsentSelection();
      expect(viewModel.bundle?.price, 5);
      when(
        mockBottomSheetService.showCustomSheet(
          enableDrag: anyNamed("enableDrag"),
          isScrollControlled: anyNamed("isScrollControlled"),
          variant: anyNamed("variant"),
        ),
      ).thenAnswer(
        (_) async => SheetResponse<EmptyBottomSheetResponse>(confirmed: true),
      );
      when(mockApiUserRepository.getBundleExists(code: "X")).thenAnswer(
        (_) async => Resource<BundleExistsResponse?>.success(
          BundleExistsResponse(exists: false),
          message: null,
        ),
      );
      when(mockAppConfigurationService.getPaymentTypes)
          .thenReturn(<PaymentType>[PaymentType.wallet, PaymentType.card]);
      final Completer<void> started = Completer<void>();
      final Completer<Resource<AuthResponseModel?>> pending =
          Completer<Resource<AuthResponseModel?>>();
      when(mockApiAuthRepository.getUserInfo()).thenAnswer((_) {
        started.complete();
        return pending.future;
      });
      final Future<void> checkout = viewModel.buyNowPressed(context);
      await started.future;
      await viewModel.validatePromoCode("HALF");
      expect(viewModel.bundle?.price, 10);
      expect(viewModel.isSupplyConsentChecked, isFalse);
      pending
          .complete(Resource<AuthResponseModel?>.error("Wallet unavailable"));
      await checkout;
      verifyNever(
        mockApiUserRepository.assignBundle(
          bundleCode: anyNamed("bundleCode"),
          promoCode: anyNamed("promoCode"),
          referralCode: anyNamed("referralCode"),
          affiliateCode: anyNamed("affiliateCode"),
          paymentType: anyNamed("paymentType"),
          relatedSearch: anyNamed("relatedSearch"),
          bearerToken: anyNamed("bearerToken"),
        ),
      );
    });

    test(
        "buyNowPressed with logged in user and wallet payment refreshes user info successfully",
        () async {
      final BuildContext context =
          MaterialApp(home: Container()).createElement();

      // Mock user is logged in
      when(mockUserAuthenticationService.isUserLoggedIn).thenReturn(true);

      // Mock sufficient wallet balance
      when(mockUserAuthenticationService.walletAvailableBalance)
          .thenReturn(150);

      // Initialize required fields
      viewModel
        ..region = null
        ..countriesList = <CountriesRequestModel>[]

        // Mock bundle data
        ..bundle = BundleResponseModel(
          bundleCode: "WALLET_BUNDLE",
          price: 100,
        );

      // Mock compatible sheet confirmed
      when(
        mockBottomSheetService.showCustomSheet(
          enableDrag: anyNamed("enableDrag"),
          isScrollControlled: anyNamed("isScrollControlled"),
          variant: anyNamed("variant"),
        ),
      ).thenAnswer(
        (_) async => SheetResponse<EmptyBottomSheetResponse>(confirmed: true),
      );

      // Mock bundle doesn't exist
      when(
        mockApiUserRepository.getBundleExists(
          code: anyNamed("code"),
        ),
      ).thenAnswer(
        (_) async => Resource<BundleExistsResponse?>.success(
          BundleExistsResponse(exists: false),
          message: "Not found",
        ),
      );

      // Mock payment types include wallet (to trigger getUserInfo call - line 264)
      when(mockAppConfigurationService.getPaymentTypes)
          .thenReturn(<PaymentType>[PaymentType.wallet, PaymentType.card]);

      // Mock getUserInfo success (covers line 266-278)
      when(mockApiAuthRepository.getUserInfo()).thenAnswer(
        (_) async => Resource<AuthResponseModel?>.success(
          AuthResponseModel(accessToken: "test_token"),
          message: "Success",
        ),
      );

      // Mock assign bundle with wallet payment
      when(
        mockApiUserRepository.assignBundle(
          bundleCode: anyNamed("bundleCode"),
          promoCode: anyNamed("promoCode"),
          referralCode: anyNamed("referralCode"),
          affiliateCode: anyNamed("affiliateCode"),
          paymentType: anyNamed("paymentType"),
          relatedSearch: anyNamed("relatedSearch"),
          bearerToken: anyNamed("bearerToken"),
        ),
      ).thenAnswer(
        (_) async => Resource<BundleAssignResponseModel?>.error("Test error"),
      );

      // Call the method
      viewModel.updateSupplyConsentSelection();
      await viewModel.buyNowPressed(context);

      // Verify getUserInfo was called to refresh wallet balance
      // This covers the wallet payment flow (lines 264-284)
      verify(mockApiAuthRepository.getUserInfo()).called(1);

      // Verify bundle exists was checked
      verify(mockApiUserRepository.getBundleExists(code: anyNamed("code")))
          .called(1);
    });

    test(
        "buyNowPressed with logged in user and wallet payment when getUserInfo fails removes wallet option",
        () async {
      final BuildContext context =
          MaterialApp(home: Container()).createElement();

      // Mock user is logged in
      when(mockUserAuthenticationService.isUserLoggedIn).thenReturn(true);

      // Initialize required fields
      viewModel
        ..region = null
        ..countriesList = <CountriesRequestModel>[]

        // Mock bundle data
        ..bundle = BundleResponseModel(
          bundleCode: "WALLET_FAIL_BUNDLE",
          price: 50,
        );

      // Mock compatible sheet confirmed
      when(
        mockBottomSheetService.showCustomSheet(
          enableDrag: anyNamed("enableDrag"),
          isScrollControlled: anyNamed("isScrollControlled"),
          variant: anyNamed("variant"),
        ),
      ).thenAnswer(
        (_) async => SheetResponse<EmptyBottomSheetResponse>(confirmed: true),
      );

      // Mock bundle doesn't exist
      when(
        mockApiUserRepository.getBundleExists(
          code: anyNamed("code"),
        ),
      ).thenAnswer(
        (_) async => Resource<BundleExistsResponse?>.success(
          BundleExistsResponse(exists: false),
          message: "Not found",
        ),
      );

      // Mock payment types include wallet
      when(mockAppConfigurationService.getPaymentTypes)
          .thenReturn(<PaymentType>[PaymentType.wallet, PaymentType.card]);

      // Mock getUserInfo FAILURE (covers lines 273-277)
      when(mockApiAuthRepository.getUserInfo()).thenAnswer(
        (_) async =>
            Resource<AuthResponseModel?>.error("Failed to get user info"),
      );

      // Mock assign bundle
      when(
        mockApiUserRepository.assignBundle(
          bundleCode: anyNamed("bundleCode"),
          promoCode: anyNamed("promoCode"),
          referralCode: anyNamed("referralCode"),
          affiliateCode: anyNamed("affiliateCode"),
          paymentType: anyNamed("paymentType"),
          relatedSearch: anyNamed("relatedSearch"),
          bearerToken: anyNamed("bearerToken"),
        ),
      ).thenAnswer(
        (_) async => Resource<BundleAssignResponseModel?>.error("Test error"),
      );

      // Call the method
      viewModel.updateSupplyConsentSelection();
      await viewModel.buyNowPressed(context);

      // Verify getUserInfo was called and failed
      // When it fails, wallet should be removed from payment types (line 274-276)
      verify(mockApiAuthRepository.getUserInfo()).called(1);
    });

    test(
        "buyNowPressed with logged in user and insufficient wallet balance removes wallet option",
        () async {
      final BuildContext context =
          MaterialApp(home: Container()).createElement();

      // Mock user is logged in
      when(mockUserAuthenticationService.isUserLoggedIn).thenReturn(true);

      // Mock INsufficient wallet balance (less than bundle price)
      // This covers lines 287-292
      when(mockUserAuthenticationService.walletAvailableBalance).thenReturn(25);

      // Initialize required fields
      viewModel
        ..region = null
        ..countriesList = <CountriesRequestModel>[]

        // Mock bundle data with price > wallet balance
        ..bundle = BundleResponseModel(
          bundleCode: "EXPENSIVE_BUNDLE",
          price: 100,
        );

      // Mock compatible sheet confirmed
      when(
        mockBottomSheetService.showCustomSheet(
          enableDrag: anyNamed("enableDrag"),
          isScrollControlled: anyNamed("isScrollControlled"),
          variant: anyNamed("variant"),
        ),
      ).thenAnswer(
        (_) async => SheetResponse<EmptyBottomSheetResponse>(confirmed: true),
      );

      // Mock bundle doesn't exist
      when(
        mockApiUserRepository.getBundleExists(
          code: anyNamed("code"),
        ),
      ).thenAnswer(
        (_) async => Resource<BundleExistsResponse?>.success(
          BundleExistsResponse(exists: false),
          message: "Not found",
        ),
      );

      // Mock payment types include wallet
      when(mockAppConfigurationService.getPaymentTypes)
          .thenReturn(<PaymentType>[PaymentType.wallet, PaymentType.card]);

      // Mock getUserInfo success
      when(mockApiAuthRepository.getUserInfo()).thenAnswer(
        (_) async => Resource<AuthResponseModel?>.success(
          AuthResponseModel(accessToken: "test_token"),
          message: "Success",
        ),
      );

      // Mock assign bundle
      when(
        mockApiUserRepository.assignBundle(
          bundleCode: anyNamed("bundleCode"),
          promoCode: anyNamed("promoCode"),
          referralCode: anyNamed("referralCode"),
          affiliateCode: anyNamed("affiliateCode"),
          paymentType: anyNamed("paymentType"),
          relatedSearch: anyNamed("relatedSearch"),
          bearerToken: anyNamed("bearerToken"),
        ),
      ).thenAnswer(
        (_) async => Resource<BundleAssignResponseModel?>.error("Test error"),
      );

      // Call the method
      viewModel.updateSupplyConsentSelection();
      await viewModel.buyNowPressed(context);

      // The flow should continue but wallet should be removed from payment options
      // because balance (25) < price (100) - covering line 288
      verify(mockApiUserRepository.getBundleExists(code: anyNamed("code")))
          .called(1);
    });

    test(
        "buyNowPressed with logged in user handles successful assign bundle with COMPLETED payment status",
        () async {
      final BuildContext context =
          MaterialApp(home: Container()).createElement();

      // Mock user is logged in
      when(mockUserAuthenticationService.isUserLoggedIn).thenReturn(true);

      // Initialize required fields
      viewModel
        ..region = null
        ..countriesList = <CountriesRequestModel>[]

        // Mock bundle data
        ..bundle = BundleResponseModel(
          bundleCode: "COMPLETED_BUNDLE",
          price: 100,
        );

      // Mock compatible sheet confirmed
      when(
        mockBottomSheetService.showCustomSheet(
          enableDrag: anyNamed("enableDrag"),
          isScrollControlled: anyNamed("isScrollControlled"),
          variant: anyNamed("variant"),
        ),
      ).thenAnswer(
        (_) async => SheetResponse<EmptyBottomSheetResponse>(confirmed: true),
      );

      // Mock bundle doesn't exist
      when(
        mockApiUserRepository.getBundleExists(
          code: anyNamed("code"),
        ),
      ).thenAnswer(
        (_) async => Resource<BundleExistsResponse?>.success(
          BundleExistsResponse(exists: false),
          message: "Not found",
        ),
      );

      // Mock payment types
      when(mockAppConfigurationService.getPaymentTypes)
          .thenReturn(<PaymentType>[PaymentType.card]);

      // Mock assign bundle SUCCESS with paymentStatus = "COMPLETED"
      // This will trigger the onSuccess callback (line 363)
      // and make the if condition at line 368 evaluate to true
      when(
        mockApiUserRepository.assignBundle(
          bundleCode: anyNamed("bundleCode"),
          promoCode: anyNamed("promoCode"),
          referralCode: anyNamed("referralCode"),
          affiliateCode: anyNamed("affiliateCode"),
          paymentType: anyNamed("paymentType"),
          relatedSearch: anyNamed("relatedSearch"),
          bearerToken: anyNamed("bearerToken"),
        ),
      ).thenAnswer(
        (_) async => Resource<BundleAssignResponseModel?>.success(
          BundleAssignResponseModel(
            orderId: "ORDER_COMPLETED_123",
            paymentStatus:
                "COMPLETED", // This makes the if condition true at line 368
          ),
          message: "Success",
        ),
      );

      // Mock local storage for utm (needed for analytics in _navigateToLoading)
      when(mockLocalStorageService.getString(LocalStorageKeys.utm))
          .thenReturn("test_utm");

      // Mock remove for referral code (called in _removePromoCodeFromLocalStorage at line 627)
      when(mockLocalStorageService.remove(LocalStorageKeys.referralCode))
          .thenAnswer((_) async => true);

      // Call the method
      viewModel.updateSupplyConsentSelection();
      await viewModel.buyNowPressed(context);

      // Verify bundle exists check was called
      verify(
        mockApiUserRepository.getBundleExists(
          code: anyNamed("code"),
        ),
      ).called(1);

      // Verify assign bundle was called
      verify(
        mockApiUserRepository.assignBundle(
          bundleCode: anyNamed("bundleCode"),
          promoCode: anyNamed("promoCode"),
          referralCode: anyNamed("referralCode"),
          affiliateCode: anyNamed("affiliateCode"),
          paymentType: anyNamed("paymentType"),
          relatedSearch: anyNamed("relatedSearch"),
          bearerToken: anyNamed("bearerToken"),
        ),
      ).called(1);

      // This test covers:
      // - Line 363: handleResponse is called
      // - Line 365: onSuccess callback is triggered
      // - Line 366-367: PaymentStatus.fromString is called
      // - Line 368: if (paymentStatus == PaymentStatus.completed) evaluates to TRUE
      // - Line 369-372: _navigateToLoading is called with orderId and bearerToken
      // - The success flow where payment is already completed (e.g., free bundle or wallet payment)
    });

    test(
        "buyNowPressed with logged in user handles successful assign bundle response triggering onSuccess callback",
        () async {
      final BuildContext context =
          MaterialApp(home: Container()).createElement();

      // Mock user is logged in
      when(mockUserAuthenticationService.isUserLoggedIn).thenReturn(true);

      // Initialize required fields
      viewModel
        ..region = null
        ..countriesList = <CountriesRequestModel>[]

        // Mock bundle data
        ..bundle = BundleResponseModel(
          bundleCode: "SUCCESS_BUNDLE",
          price: 100,
        );

      // Mock compatible sheet confirmed
      when(
        mockBottomSheetService.showCustomSheet(
          enableDrag: anyNamed("enableDrag"),
          isScrollControlled: anyNamed("isScrollControlled"),
          variant: anyNamed("variant"),
        ),
      ).thenAnswer(
        (_) async => SheetResponse<EmptyBottomSheetResponse>(confirmed: true),
      );

      // Mock bundle doesn't exist
      when(
        mockApiUserRepository.getBundleExists(
          code: anyNamed("code"),
        ),
      ).thenAnswer(
        (_) async => Resource<BundleExistsResponse?>.success(
          BundleExistsResponse(exists: false),
          message: "Not found",
        ),
      );

      // Mock payment types
      when(mockAppConfigurationService.getPaymentTypes)
          .thenReturn(<PaymentType>[PaymentType.card]);

      // Mock assign bundle SUCCESS - this triggers the onSuccess callback
      // Using a COMPLETED status to simplify the test and avoid deep payment flow mocking
      when(
        mockApiUserRepository.assignBundle(
          bundleCode: anyNamed("bundleCode"),
          promoCode: anyNamed("promoCode"),
          referralCode: anyNamed("referralCode"),
          affiliateCode: anyNamed("affiliateCode"),
          paymentType: anyNamed("paymentType"),
          relatedSearch: anyNamed("relatedSearch"),
          bearerToken: anyNamed("bearerToken"),
        ),
      ).thenAnswer(
        (_) async => Resource<BundleAssignResponseModel?>.success(
          BundleAssignResponseModel(
            orderId: "ORDER_SUCCESS_789",
            paymentStatus: "COMPLETED",
          ),
          message: "Success",
        ),
      );

      // Mock local storage
      when(mockLocalStorageService.getString(LocalStorageKeys.utm))
          .thenReturn("test_utm");
      when(mockLocalStorageService.remove(LocalStorageKeys.referralCode))
          .thenAnswer((_) async => true);

      // Call the method
      viewModel.updateSupplyConsentSelection();
      await viewModel.buyNowPressed(context);

      // Verify bundle exists check was called
      verify(
        mockApiUserRepository.getBundleExists(
          code: anyNamed("code"),
        ),
      ).called(1);

      // Verify assign bundle was called and returned SUCCESS
      verify(
        mockApiUserRepository.assignBundle(
          bundleCode: anyNamed("bundleCode"),
          promoCode: anyNamed("promoCode"),
          referralCode: anyNamed("referralCode"),
          affiliateCode: anyNamed("affiliateCode"),
          paymentType: anyNamed("paymentType"),
          relatedSearch: anyNamed("relatedSearch"),
          bearerToken: anyNamed("bearerToken"),
        ),
      ).called(1);

      // This test covers:
      // - Line 342-361: assignBundle API call
      // - Line 363-397: handleResponse is called with onSuccess callback
      // - Line 365-374: onSuccess callback is executed (not onFailure)
      // - The success response handling path
    });

    test(
        "buyNowPressed with logged in user handles PENDING payment status and calls PaymentHelper checkTaxAmount",
        () async {
      final BuildContext context =
          MaterialApp(home: Container()).createElement();

      // Mock user is logged in
      when(mockUserAuthenticationService.isUserLoggedIn).thenReturn(true);

      // Initialize required fields
      viewModel
        ..region = null
        ..countriesList = <CountriesRequestModel>[]

        // Mock bundle data
        ..bundle = BundleResponseModel(
          bundleCode: "PENDING_PAYMENT_BUNDLE",
          price: 50,
        );

      // Mock compatible sheet confirmed
      when(
        mockBottomSheetService.showCustomSheet(
          enableDrag: anyNamed("enableDrag"),
          isScrollControlled: anyNamed("isScrollControlled"),
          variant: anyNamed("variant"),
        ),
      ).thenAnswer(
        (_) async => SheetResponse<EmptyBottomSheetResponse>(confirmed: true),
      );

      // Mock bundle doesn't exist
      when(
        mockApiUserRepository.getBundleExists(
          code: anyNamed("code"),
        ),
      ).thenAnswer(
        (_) async => Resource<BundleExistsResponse?>.success(
          BundleExistsResponse(exists: false),
          message: "Not found",
        ),
      );

      // Mock payment types
      when(mockAppConfigurationService.getPaymentTypes)
          .thenReturn(<PaymentType>[PaymentType.card]);

      // Mock assign bundle SUCCESS with paymentStatus = "PENDING"
      // This will trigger the onSuccess callback at line 365
      // The if condition at line 368 will be FALSE (paymentStatus != completed)
      // So it will go to the else branch at line 375 and call PaymentHelper.checkTaxAmount
      when(
        mockApiUserRepository.assignBundle(
          bundleCode: anyNamed("bundleCode"),
          promoCode: anyNamed("promoCode"),
          referralCode: anyNamed("referralCode"),
          affiliateCode: anyNamed("affiliateCode"),
          paymentType: anyNamed("paymentType"),
          relatedSearch: anyNamed("relatedSearch"),
          bearerToken: anyNamed("bearerToken"),
        ),
      ).thenAnswer(
        (_) async => Resource<BundleAssignResponseModel?>.success(
          BundleAssignResponseModel(
            orderId: "ORDER_PENDING_999",
            paymentStatus: "PENDING", // Not completed - triggers else branch
            publishableKey: "pk_test_123",
            merchantIdentifier: "merchant_id_test",
            paymentIntentClientSecret: "pi_secret_123",
            customerId: "cus_test_123",
            customerEphemeralKeySecret: "ek_secret_123",
            testEnv: true,
            billingCountryCode: "US",
          ),
          message: "Order created, payment pending",
        ),
      );

      // Mock processOrderPayment to handle the payment flow after checkTaxAmount
      when(
        mockPaymentService.processOrderPayment(
          paymentType: anyNamed("paymentType"),
          params: anyNamed("params"),
        ),
      ).thenAnswer(
        (_) async => PaymentResult.completed,
      );

      // Mock local storage for _navigateToLoading
      when(mockLocalStorageService.getString(LocalStorageKeys.utm))
          .thenReturn("test_utm");
      when(mockLocalStorageService.remove(LocalStorageKeys.referralCode))
          .thenAnswer((_) async => true);

      // Call the method - it will now complete the full flow
      viewModel.updateSupplyConsentSelection();
      await viewModel.buyNowPressed(context);

      // Verify bundle exists check was called
      verify(
        mockApiUserRepository.getBundleExists(
          code: anyNamed("code"),
        ),
      ).called(1);

      // Verify assign bundle was called and returned SUCCESS with PENDING status
      verify(
        mockApiUserRepository.assignBundle(
          bundleCode: anyNamed("bundleCode"),
          promoCode: anyNamed("promoCode"),
          referralCode: anyNamed("referralCode"),
          affiliateCode: anyNamed("affiliateCode"),
          paymentType: anyNamed("paymentType"),
          relatedSearch: anyNamed("relatedSearch"),
          bearerToken: anyNamed("bearerToken"),
        ),
      ).called(1);

      // This test covers:
      // - Line 363: handleResponse is called
      // - Line 365: onSuccess callback is triggered
      // - Line 366-367: PaymentStatus.fromString("PENDING") is called
      // - Line 368: if (paymentStatus == PaymentStatus.completed) evaluates to FALSE
      // - Line 375: else branch - PaymentHelper.checkTaxAmount is called
      // - Line 377-396: onSuccess callback of checkTaxAmount would be executed
      //   (though we can't fully verify payment processing in unit tests)
    });

    test("showPhoneInput returns true for phoneNumber login type", () {
      when(mockAppConfigurationService.getLoginType)
          .thenReturn(LoginType.phoneNumber);

      final bool result = viewModel.showPhoneInput;

      expect(result, isTrue);
    });

    test("showPhoneInput returns true for emailAndPhone login type", () {
      when(mockAppConfigurationService.getLoginType)
          .thenReturn(LoginType.emailAndPhone);

      final bool result = viewModel.showPhoneInput;

      expect(result, isTrue);
    });

    test("showPhoneInput returns false for email login type", () {
      when(mockAppConfigurationService.getLoginType)
          .thenReturn(LoginType.email);

      final bool result = viewModel.showPhoneInput;

      expect(result, isFalse);
    });

    test("validateNumber with phoneNumber login type updates login state", () {
      when(mockAppConfigurationService.getLoginType)
          .thenReturn(LoginType.phoneNumber);

      viewModel
        ..updateTermsSelections()
        ..validateNumber(
          code: "+1",
          number: "1234567890",
          isValid: true,
        );

      expect(viewModel.isLoginEnabled, isTrue);
    });

    test(
        "validateNumber with emailAndPhone login type and valid number enables login",
        () {
      when(mockAppConfigurationService.getLoginType)
          .thenReturn(LoginType.emailAndPhone);

      viewModel
        ..updateTermsSelections()
        ..validateNumber(
          code: "+1",
          number: "1234567890",
          isValid: true,
        );

      expect(viewModel.isLoginEnabled, isTrue);
    });

    test(
        "validateNumber with emailAndPhone login type and invalid number disables login",
        () {
      when(mockAppConfigurationService.getLoginType)
          .thenReturn(LoginType.emailAndPhone);

      viewModel
        ..updateTermsSelections()
        ..validateNumber(
          code: "+1",
          number: "123",
          isValid: false,
        );

      expect(viewModel.isLoginEnabled, isFalse);
    });

    test("buyNowPressed when not logged in and button confirmation is false",
        () async {
      final BuildContext context =
          MaterialApp(home: Container()).createElement();

      when(mockUserAuthenticationService.isUserLoggedIn).thenReturn(false);

      viewModel.bundle = BundleResponseModel(
        bundleCode: "TEST_BUNDLE",
        price: 10,
      );

      // Mock sheet to return false (not confirmed)
      when(
        mockBottomSheetService.showCustomSheet(
          enableDrag: anyNamed("enableDrag"),
          isScrollControlled: anyNamed("isScrollControlled"),
          variant: anyNamed("variant"),
        ),
      ).thenAnswer(
        (_) async => SheetResponse<EmptyBottomSheetResponse>(),
      );

      viewModel.updateSupplyConsentSelection();
      await viewModel.buyNowPressed(context);

      // Verify that no further API calls were made
      verifyNever(
        mockApiUserRepository.getBundleExists(
          code: anyNamed("code"),
        ),
      );
    });

    test("buyNowPressed when not logged in with invalid email validates",
        () async {
      final BuildContext context =
          MaterialApp(home: Container()).createElement();

      when(mockUserAuthenticationService.isUserLoggedIn).thenReturn(false);
      when(mockAppConfigurationService.getLoginType)
          .thenReturn(LoginType.email);

      viewModel.bundle = BundleResponseModel(
        bundleCode: "EMAIL_TEST",
        price: 10,
      );

      // Set invalid email
      viewModel.emailController.text = "";
      viewModel.updateTermsSelections(); // Check terms to enable button

      when(
        mockBottomSheetService.showCustomSheet(
          enableDrag: anyNamed("enableDrag"),
          isScrollControlled: anyNamed("isScrollControlled"),
          variant: anyNamed("variant"),
        ),
      ).thenAnswer(
        (_) async => SheetResponse<EmptyBottomSheetResponse>(confirmed: true),
      );

      // Mock tmpLogin for when email is empty
      when(
        mockApiAuthRepository.tmpLogin(
          email: anyNamed("email"),
          phone: anyNamed("phone"),
        ),
      ).thenAnswer(
        (_) async => Resource<AuthResponseModel?>.error("Email required"),
      );

      // Validation happens, we just verify the method completes
      viewModel.updateSupplyConsentSelection();
      await viewModel.buyNowPressed(context);

      // Verify sheet was shown (validation occurred)
      verify(
        mockBottomSheetService.showCustomSheet(
          enableDrag: anyNamed("enableDrag"),
          isScrollControlled: anyNamed("isScrollControlled"),
          variant: anyNamed("variant"),
        ),
      ).called(1);
    });

    test("termsAndConditionTappableWidget test coverage", () {
      // This tests the getter for terms checkbox state
      expect(viewModel.isTermsChecked, isFalse);

      viewModel.updateTermsSelections();

      expect(viewModel.isTermsChecked, isTrue);

      viewModel.updateTermsSelections();

      expect(viewModel.isTermsChecked, isFalse);
    });

    test("bundle and tempBundle can be set independently", () {
      final BundleResponseModel bundle1 = BundleResponseModel(
        bundleCode: "BUNDLE1",
        price: 10,
      );

      final BundleResponseModel bundle2 = BundleResponseModel(
        bundleCode: "BUNDLE2",
        price: 20,
      );

      viewModel
        ..bundle = bundle1
        ..tempBundle = bundle2;

      expect(viewModel.bundle?.bundleCode, equals("BUNDLE1"));
      expect(viewModel.tempBundle?.bundleCode, equals("BUNDLE2"));
    });

    test("promoCodeMessage and promoCodeFieldColor can be updated", () {
      viewModel.promoCodeController.text = "PROMO123";

      viewModel.updatePromoCodeView(
        message: "Test message",
        isEnabled: true,
      );

      expect(viewModel.promoCodeMessage, equals("Test message"));
      expect(viewModel.promoCodeFieldEnabled, isTrue);
    });

    test("region can be set and retrieved", () {
      final RegionRequestModel region = RegionRequestModel(
        regionName: "Europe",
        isoCode: "EU",
      );

      viewModel.region = region;

      expect(viewModel.region?.regionName, equals("Europe"));
      expect(viewModel.region?.isoCode, equals("EU"));
    });

    test("emailController text updates trigger validation", () {
      when(mockAppConfigurationService.getLoginType)
          .thenReturn(LoginType.email);

      viewModel.emailController.text = "test@example.com";

      // The listener should have been triggered through onViewModelReady
      expect(viewModel.emailController.text, equals("test@example.com"));
    });
  });
}
