import "dart:async";
import "dart:io";

import "package:easy_localization/easy_localization.dart";
import "package:esim_open_source/app/environment/app_environment.dart";
import "package:esim_open_source/di/locator.dart";
import "package:esim_open_source/domain/data/request/related_search.dart";
import "package:esim_open_source/domain/data/response/auth/auth_response_model.dart";
import "package:esim_open_source/domain/data/response/bundles/bundle_assign_response_model.dart";
import "package:esim_open_source/domain/data/response/bundles/bundle_exists_response.dart";
import "package:esim_open_source/domain/data/response/bundles/bundle_response_model.dart";
import "package:esim_open_source/domain/data/response/bundles/country_response_model.dart";
import "package:esim_open_source/domain/repository/api_auth_repository.dart";
import "package:esim_open_source/domain/repository/services/analytics_service.dart";
import "package:esim_open_source/domain/repository/services/local_storage_service.dart";
import "package:esim_open_source/domain/repository/services/payment_service.dart";
import "package:esim_open_source/domain/use_case/auth/tmp_login_use_case.dart";
import "package:esim_open_source/domain/use_case/base_use_case.dart";
import "package:esim_open_source/domain/use_case/bundles/get_bundles_by_countries_use_case.dart";
import "package:esim_open_source/domain/use_case/promotion/validate_promo_code_use_case.dart";
import "package:esim_open_source/domain/use_case/user/assign_user_bundle_use_case.dart";
import "package:esim_open_source/domain/use_case/user/get_bundle_exists_use_case.dart";
import "package:esim_open_source/domain/use_case/user/get_user_info_use_case.dart";
import "package:esim_open_source/domain/util/network_constants.dart";
import "package:esim_open_source/domain/util/resource.dart";
import "package:esim_open_source/presentation/enums/bottomsheet_type.dart";
import "package:esim_open_source/presentation/enums/login_type.dart";
import "package:esim_open_source/presentation/enums/payment_type.dart";
import "package:esim_open_source/presentation/enums/view_state.dart";
import "package:esim_open_source/presentation/extensions/helper_extensions.dart";
import "package:esim_open_source/presentation/extensions/navigation_service_extensions.dart";
import "package:esim_open_source/presentation/models/payment_request_params.dart";
import "package:esim_open_source/presentation/models/promo_plan.dart";
import "package:esim_open_source/presentation/setup_bottom_sheet_ui.dart";
import "package:esim_open_source/presentation/shared/action_helpers.dart";
import "package:esim_open_source/presentation/shared/in_app_redirection_heper.dart";
import "package:esim_open_source/presentation/shared/ui_helpers.dart";
import "package:esim_open_source/presentation/views/base/base_model.dart";
import "package:esim_open_source/presentation/views/home_flow_views/data_plans_view/purchase_loading_view/purchase_loading_view.dart";
import "package:esim_open_source/presentation/views/home_flow_views/data_plans_view/purchase_loading_view/purchase_loading_view_model.dart";
import "package:esim_open_source/presentation/views/home_flow_views/data_plans_view/verify_purchase_view/verify_purchase_view.dart";
import "package:esim_open_source/presentation/views/home_flow_views/main_page/home_pager.dart";
import "package:esim_open_source/presentation/views/home_flow_views/main_page/home_pager_view_model.dart";
import "package:esim_open_source/translations/locale_keys.g.dart";
import "package:esim_open_source/utils/order_status_enum.dart";
import "package:esim_open_source/utils/payment_helper.dart";
import "package:flutter/material.dart";
import "package:phone_input/phone_input_package.dart";
import "package:stacked_services/stacked_services.dart";

class BundleDetailBottomSheetViewModel extends BaseModel {
  //#region UseCases
  final TmpLoginUseCase tmpLoginUseCase = TmpLoginUseCase(locator());
  final GetBundleExistsUseCase getBundleExistsUseCase =
      GetBundleExistsUseCase(locator());
  final ValidatePromoCodeUseCase validatePromoCodeUseCase =
      ValidatePromoCodeUseCase(locator());

  //#endregion

  //#region Variables
  late RegionRequestModel? region;
  late BundleResponseModel? bundle;
  late BundleResponseModel? tempBundle;
  late List<CountriesRequestModel>? countriesList;

  PhoneController phoneController =
      PhoneController(const PhoneNumber(isoCode: IsoCode.LB, nsn: ""));

  bool _isTermsChecked = false;
  bool _isLoginEnabled = false;
  bool _isValidPhoneNumber = false;

  // Express consent to immediate supply of digital content. Required to
  // lawfully waive the 14-day right of withdrawal (Forbrugeraftaleloven § 18),
  // so it must be an active opt-in and can never start out ticked. Applies to
  // logged-in users as well as guests — accepting the Terms is not this
  // consent.
  bool _isSupplyConsentChecked = false;

  final TextEditingController _emailController = TextEditingController();

  String? _promoCode;
  String? _unappliedSavedCode;
  String? _emailErrorMessage;

  String get emailErrorMessage => _emailErrorMessage ?? "";

  bool get isTermsChecked => _isTermsChecked;

  bool get isSupplyConsentChecked => _isSupplyConsentChecked;

  bool get isLoginEnabled => _isLoginEnabled;

  TextEditingController get emailController => _emailController;

  bool get isPromoCodeEnabled =>
      AppEnvironment.appEnvironmentHelper.enablePromoCode;

  /// Opens the regular login flow; after login the app returns to the home
  /// screen and reopens this plan's sheet (same redirection the plan lists
  /// use for guests when guest checkout is off).
  Future<void> promoLoginTapped() async {
    final BundleResponseModel? selectedBundle = bundle;
    await navigationService.navigateToLoginScreen(
      redirection: selectedBundle == null
          ? null
          : InAppRedirection.purchase(
              PurchaseBundleBottomSheetArgs(
                region,
                countriesList,
                selectedBundle,
              ),
            ),
    );
  }

  bool get isPurchaseButtonEnabled {
    if (isBusy || !_isSupplyConsentChecked) {
      return false;
    }
    if (isUserLoggedIn) {
      return true;
    }
    return _isLoginEnabled;
  }

  //Promo code sub view
  bool isPromoCodeExpanded = false;

  String get _referralCode =>
      localStorageService.getString(LocalStorageKeys.referralCode) ?? "";
  final TextEditingController _promoCodeController = TextEditingController();

  TextEditingController get promoCodeController => _promoCodeController;

  String promoCodeMessage = "";
  bool promoCodeFieldEnabled = true;
  Color? promoCodeFieldColor;
  List<CountryResponseModel>? _promoCountries;
  List<CountryResponseModel>? get promoCountries => _promoCountries;

  // Coverage is independent of which countries have usable catalog IDs.
  Set<String> _coveredCountries = const <String>{};
  Set<String> get coveredCountries => _coveredCountries;

  // The API supplies the offer's ISO3 list only after a plan mismatch.
  // Use the same names and search aliases as On Land, even with a partial cache.
  List<CountryResponseModel>? _resolvePromoCountries(GeneralError? error) {
    final Object? codes = error?.details?["free1gbCountries"];
    if (codes is! List || codes.isEmpty) {
      return null;
    }
    final Set<String> allowed =
        codes.whereType<String>().where(RegExp(r"^[A-Z]{3}$").hasMatch).toSet();
    _coveredCountries = allowed;
    if (allowed.isEmpty) {
      return null;
    }
    // A cold or outdated home cache must not leave a tappable ISO code with
    // no catalog ID. Prefer current server IDs and keep local search aliases.
    final Map<String, CountryResponseModel> catalog =
        <String, CountryResponseModel>{
      for (final CountryResponseModel country
          in countries ?? <CountryResponseModel>[])
        if ((country.country?.trim().isNotEmpty ?? false) &&
            (country.id?.trim().isNotEmpty ?? false))
          country.iso3Code?.toUpperCase() ?? "": country,
    };
    final Object? destinations = error?.details?["free1gbDestinations"];
    if (destinations is Map<String, dynamic>) {
      for (final String code in allowed) {
        if (destinations[code]
            case {"id": final String id, "country": final String name}) {
          if (id.trim().isEmpty || name.trim().isEmpty) {
            continue;
          }
          final CountryResponseModel? local = catalog[code];
          catalog[code] = CountryResponseModel(
            country: name,
            id: id,
            iso3Code: code,
            alternativeCountry: local?.alternativeCountry,
            countryCode: local?.countryCode,
          );
        }
      }
    }
    final String? current = bundle?.bundleCategory?.type == "COUNTRY"
        ? bundle?.countries?.singleOrNull?.iso3Code?.toUpperCase()
        : null;
    final List<CountryResponseModel> resolved = <CountryResponseModel>[
      for (final String code in allowed)
        if (catalog[code] case final CountryResponseModel country) country,
    ]..sort(
        (CountryResponseModel a, CountryResponseModel b) =>
            a.country!.compareTo(b.country!),
      );
    // For a size mismatch, put the customer's own destination within reach.
    final int index = resolved.indexWhere(
      (CountryResponseModel c) => c.iso3Code?.toUpperCase() == current,
    );
    if (index > 0) {
      resolved.insert(0, resolved.removeAt(index));
    }
    return resolved.isEmpty ? null : resolved;
  }

  IconData get promoCodeFieldIcon {
    if (promoCodeFieldEnabled) {
      return Icons.error_outline;
    }
    return Icons.check_circle_outline;
  }

  String get promoCodeButtonText {
    if (promoCodeFieldEnabled) {
      return LocaleKeys.promoCodeView_buttonText.tr();
    }
    return LocaleKeys.promoCodeView_cancelButtonText.tr();
  }

  bool get showPhoneInput {
    switch (AppEnvironment.appEnvironmentHelper.loginType) {
      case LoginType.email:
      case LoginType.emailAndPhoneAndEmailVerification:
        return false;
      case LoginType.phoneNumber:
      case LoginType.emailAndPhone:
      case LoginType.emailAndPhoneAndBothVerification:
        return true;
    }
  }

  //#endregion

  //#region Functions
  @override
  void onViewModelReady() {
    super.onViewModelReady();
    _emailController.addListener(_validateForm);
    _promoCodeController.addListener(_onPromoCodeTextChanged);

    // Only validate once we can authenticate. PromotionApis.validatePromoCode
    // declares hasAuthorization => true, so firing it as a guest 401s and puts
    // an error dialog in front of the bundle — which is exactly what happens to
    // someone who opens a referral link and browses a plan before signing in.
    // The code stays in local storage, so it still applies after login.
    if (isUserLoggedIn && _referralCode.isNotEmpty) {
      unawaited(validatePromoCode(_referralCode, isReferral: true));
    }
  }

  void validateNumber({
    required String code,
    required String number,
    required bool isValid,
  }) {
    _isValidPhoneNumber = isValid;
    _validateForm();
  }

  void updateTermsSelections() {
    _isTermsChecked = !_isTermsChecked;
    notifyListeners();
    _validateForm();
  }

  void updateSupplyConsentSelection() {
    _purchaseAttempt++;
    _isSupplyConsentChecked = !_isSupplyConsentChecked;
    notifyListeners();
  }

  void expandedCallBack() {
    isPromoCodeExpanded = !isPromoCodeExpanded;
    notifyListeners();
  }

  void updatePromoCodeView({
    required bool isEnabled,
    Color? fieldColor,
    String message = "",
  }) {
    promoCodeMessage = message;
    promoCodeFieldColor = fieldColor;
    promoCodeFieldEnabled = isEnabled;
    notifyListeners();
  }

  void _validateForm() {
    switch (AppEnvironment.appEnvironmentHelper.loginType) {
      case LoginType.email:
      case LoginType.emailAndPhoneAndEmailVerification:
        final String emailAddress = _emailController.text.trim();
        _emailErrorMessage = _validateEmailAddress(emailAddress);
        _isLoginEnabled = _emailErrorMessage == "" && isTermsChecked;
      case LoginType.phoneNumber:
      case LoginType.emailAndPhone:
      case LoginType.emailAndPhoneAndBothVerification:
        _isLoginEnabled = _isValidPhoneNumber && isTermsChecked;
    }

    notifyListeners();
  }

  bool get canRemoveSavedCode =>
      promoCodeFieldEnabled &&
      _unappliedSavedCode != null &&
      _promoCodeController.text.trim().toUpperCase() == _unappliedSavedCode;

  void removeSavedCode() {
    if (isBusy || !canRemoveSavedCode) {
      return;
    }
    _dismissSavedCode();
  }

  void _dismissSavedCode() {
    _forgetSavedCode();
    isPromoCodeExpanded = false;
    _promoCodeController.clear();
    updatePromoCodeView(isEnabled: true);
  }

  void _forgetSavedCode() {
    unawaited(_removeMatchingSavedCode(_unappliedSavedCode));
    _unappliedSavedCode = null;
  }

  void _onPromoCodeTextChanged() {
    if (promoCodeFieldEnabled && _promoCodeController.text != _lastPromoText) {
      // Backspace can clear the original one character at a time. Once the
      // customer types a replacement, clearing that draft must leave the link alone.
      final String previous = _lastPromoText.trim().toUpperCase();
      final String current = _promoCodeController.text.trim().toUpperCase();
      final bool backspace = _lastSelection.isCollapsed &&
          _lastSelection.extentOffset == _lastPromoText.length &&
          current.length == previous.length - 1 &&
          previous.startsWith(current);
      _erasingSavedCode = _unappliedSavedCode != null &&
          (previous == _unappliedSavedCode || _erasingSavedCode) &&
          (current.isEmpty || backspace);
      if (_erasingSavedCode && current.isEmpty) {
        _forgetSavedCode();
        _erasingSavedCode = false;
      }
      _promoRevision++;
      _promoCountries = null;
      promoCodeMessage = "";
      promoCodeFieldColor = null;
    }
    _lastSelection = _promoCodeController.selection;
    _lastPromoText = _promoCodeController.text;
    notifyListeners();
  }

  bool _erasingSavedCode = false;
  TextSelection _lastSelection = const TextSelection.collapsed(offset: -1);
  String _lastPromoText = "";
  int _promoRevision = 0;

  String _validateEmailAddress(String text) {
    if (text.trim().isEmpty) {
      return LocaleKeys.is_required_field.tr();
    }

    if (text.trim().isValidEmail()) {
      return "";
    }

    return LocaleKeys.enter_a_valid_email_address.tr();
  }

  int _purchaseAttempt = 0;

  Future<void> buyNowPressed(BuildContext context) async {
    if (disposed || isBusy || !_isSupplyConsentChecked) {
      return;
    }
    // A wallet refresh or payment picker can outlive the customer's consent.
    final int attempt = ++_purchaseAttempt;
    final int revision = _promoRevision;
    final BundleResponseModel? selected = bundle;
    bool stillConfirmed() =>
        !disposed &&
        _isSupplyConsentChecked &&
        attempt == _purchaseAttempt &&
        revision == _promoRevision &&
        identical(bundle, selected);

    analyticsService.logEvent(
      event: AnalyticEvent.bundleDetail(
        bundleCode: bundle?.bundleCode ?? "",
        bundleName: bundle?.bundleName ?? "",
        user: analyticsUserId,
      ),
    );
    // Show compatible sheet
    SheetResponse<EmptyBottomSheetResponse>? response =
        await bottomSheetService.showCustomSheet(
      enableDrag: false,
      isScrollControlled: true,
      variant: BottomSheetType.compatibleSheetView,
    );
    if ((response?.confirmed ?? false) && stillConfirmed()) {
      // let payment sheet handle everything

      if (isUserLoggedIn) {
        //check if exists
        bool bundleExists = await _checkIfBundleExists();
        if (!stillConfirmed()) {
          return;
        }
        if (bundleExists && context.mounted) {
          BundleExistsAction bundleExistsAction = await showNativeDialog(
                params: NativeDialogParams(
                  context: context,
                  barrierDismissible: true,
                  titleText: LocaleKeys.bundleExistsView_titleText.tr(),
                  contentText: LocaleKeys.bundleExistsView_contentText.tr(),
                  buttons: <NativeButtonParams>[
                    NativeButtonParams(
                      buttonTitle:
                          LocaleKeys.bundleExistsView_buttonOneText.tr(),
                      buttonAction: () => navigationService.back(
                        result: BundleExistsAction.buyNewEsim,
                      ),
                    ),
                    NativeButtonParams(
                      buttonTitle:
                          LocaleKeys.bundleExistsView_buttonTwoText.tr(),
                      buttonAction: () => navigationService.back(
                        result: BundleExistsAction.goToEsim,
                      ),
                    ),
                  ],
                ),
              ) ??
              BundleExistsAction.close;
          if (bundleExistsAction == BundleExistsAction.buyNewEsim) {
            await _continueToPurchase(stillConfirmed);
          } else if (bundleExistsAction == BundleExistsAction.goToEsim) {
            locator<HomePagerViewModel>().changeSelectedTabIndex(index: 1);
            navigationService.clearTillFirstAndShow(HomePager.routeName);
          }
        } else {
          await _continueToPurchase(stillConfirmed);
        }
      } else {
        await _continueToPurchase(stillConfirmed);
      }
    }
  }

  Future<List<PaymentType>> _refreshWalletAndValidatePaymentTypes(
    List<PaymentType> paymentTypeList,
  ) async {
    if (!paymentTypeList.contains(PaymentType.wallet)) {
      return paymentTypeList;
    }

    List<PaymentType> updatedList = paymentTypeList;

    try {
      Resource<AuthResponseModel?> response =
          await GetUserInfoUseCase(locator<ApiAuthRepository>())
              .execute(NoParams());

      await handleResponse(
        response,
        onSuccess: (Resource<AuthResponseModel?> result) async {},
        onFailure: (Resource<AuthResponseModel?> result) async {
          updatedList = updatedList
              .where((PaymentType element) => element != PaymentType.wallet)
              .toList();
        },
      );
    } on Object catch (_) {
      updatedList = updatedList
          .where((PaymentType element) => element != PaymentType.wallet)
          .toList();
    }

    return updatedList;
  }

  List<PaymentType> _removeWalletIfInsufficientBalance(
    List<PaymentType> paymentTypeList,
    double price,
  ) {
    if (paymentTypeList.contains(PaymentType.wallet) &&
        price > userAuthenticationService.walletAvailableBalance) {
      return paymentTypeList
          .where((PaymentType element) => element != PaymentType.wallet)
          .toList();
    }
    return paymentTypeList;
  }

  Future<PaymentType?> _selectPaymentType(
    List<PaymentType> paymentTypeList,
    double price,
  ) async {
    if (paymentTypeList.length == 1) {
      return _handleSinglePaymentType(paymentTypeList.first, price);
    }

    return PaymentHelper.choosePaymentMethod(paymentTypeList);
  }

  PaymentType? _handleSinglePaymentType(PaymentType paymentType, double price) {
    if (paymentType == PaymentType.wallet) {
      if (!isUserLoggedIn) {
        return null;
      }

      final bool hasSufficientBalance =
          userAuthenticationService.walletAvailableBalance >= price;

      if (!hasSufficientBalance) {
        unawaited(showToast(LocaleKeys.no_sufficient_balance_in_wallet.tr()));
        return null;
      }
    }

    return paymentType;
  }

  Future<void> _continueToPurchase(bool Function() stillConfirmed) async {
    if (!stillConfirmed()) {
      return;
    }
    List<PaymentType> paymentTypeList = AppEnvironment.appEnvironmentHelper
        .paymentTypeList(isUserLoggedIn: isUserLoggedIn);
    final double price = bundle?.price ?? 0;

    if (price == 0) {
      _triggerAssignFlow(
        paymentType: PaymentType.card,
        stillConfirmed: stillConfirmed,
      );
      return;
    }

    paymentTypeList =
        await _refreshWalletAndValidatePaymentTypes(paymentTypeList);
    if (!stillConfirmed()) {
      return;
    }
    paymentTypeList =
        _removeWalletIfInsufficientBalance(paymentTypeList, price);

    if (paymentTypeList.isEmpty) {
      showToast(LocaleKeys.no_payment_method_available.tr());
      return;
    }

    final PaymentType? paymentType =
        await _selectPaymentType(paymentTypeList, price);
    if (paymentType != null) {
      _triggerAssignFlow(
        paymentType: paymentType,
        stillConfirmed: stillConfirmed,
      );
    }
  }

  Future<void> _triggerAssignFlow({
    required PaymentType paymentType,
    required bool Function() stillConfirmed,
  }) async {
    String? bearerToken;
    if (!isUserLoggedIn) {
      bearerToken = await _getTemporaryToken();
      if (bearerToken == null) {
        return;
      }
    }

    if (!stillConfirmed() || isBusy) {
      return;
    }
    setViewState(ViewState.busy);
    Resource<BundleAssignResponseModel?> response =
        await AssignUserBundleUseCase(locator()).execute(
      AssignUserBundleParam(
        bundleCode: bundle?.bundleCode ?? "",
        promoCode: _promoCode ?? "",
        referralCode: "",
        affiliateCode: "",
        paymentType: paymentType.type,
        bearerToken: bearerToken,
        relatedSearch: (bundle?.isCruise ?? false)
            ? RelatedSearchRequestModel(
                countries: <CountriesRequestModel>[],
              )
            : RelatedSearchRequestModel(
                region: region,
                countries: countriesList,
              ),
      ),
    );
    setViewState(ViewState.idle);

    handleResponse(
      response,
      onSuccess: (Resource<BundleAssignResponseModel?> result) async {
        analyticsService.logEvent(
          event: AnalyticEvent.createOrder(
            bundleCode: bundle?.bundleCode ?? "",
            bundleName: bundle?.bundleName ?? "",
            user: analyticsUserId,
            orderId: result.data?.orderId ?? "",
            method: paymentType.type,
          ),
        );
        PaymentStatus paymentStatus =
            PaymentStatus.fromString(result.data?.paymentStatus);
        if (paymentStatus == PaymentStatus.completed) {
          _navigateToLoading(
            result.data?.orderId ?? "",
            bearerToken,
          );
          return;
        }
        await PaymentHelper.checkTaxAmount(
          result: result,
          onError: () async {
            handleError(result);
            cancelOrder(orderID: result.data?.orderId ?? "");
          },
          onSuccess: () => _initiatePaymentRequest(
            params: PaymentRequestParams(
              secretParams: PaymentRequestSecretParams(
                paymentType: paymentType,
                publishableKey: result.data?.publishableKey ?? "",
                merchantIdentifier: result.data?.merchantIdentifier ?? "",
                paymentIntentClientSecret:
                    result.data?.paymentIntentClientSecret ?? "",
                customerEphemeralKeySecret:
                    result.data?.customerEphemeralKeySecret ?? "",
                bearerToken: bearerToken,
                test: result.data?.testEnv ?? false,
              ),
              idParams: PaymentRequestIDParams(
                orderID: result.data?.orderId ?? "",
                customerId: result.data?.customerId ?? "",
                billingCountryCode: result.data?.billingCountryCode ?? "",
                bundleCode: bundle?.bundleCode ?? "",
                bundleName: bundle?.bundleName ?? "",
              ),
            ),
          ),
        );
      },
      onFailure: (Resource<BundleAssignResponseModel?> result) async {
        if (response.error?.errorCode == timeoutErrorCode) {
          await showNativeErrorMessage(
            response.error?.message,
            LocaleKeys.processing.tr(),
          );
          return;
        }
        handleError(response);
      },
    );
  }

  Future<void> _initiatePaymentRequest({
    required PaymentRequestParams params,
  }) async {
    try {
      setViewState(ViewState.busy);

      await paymentService.prepareCheckout(
        paymentType: params.secretParams.paymentType,
        publishableKey: params.secretParams.publishableKey,
        merchantIdentifier: params.secretParams.merchantIdentifier,
      );

      analyticsService.logEvent(
        event: AnalyticEvent.stripePay(
          bundleCode: bundle?.bundleCode ?? "",
          bundleName: bundle?.bundleName ?? "",
          user: analyticsUserId,
          orderId: params.idParams.orderID,
        ),
      );
      PaymentResult paymentResult = await paymentService.processOrderPayment(
        paymentType: params.secretParams.paymentType,
        params: ProcessOrderPaymentParams(
          orderID: params.idParams.orderID,
          billingCountryCode: params.idParams.billingCountryCode,
          paymentIntentClientSecret:
              params.secretParams.paymentIntentClientSecret,
          customerId: params.idParams.customerId,
          customerEphemeralKeySecret:
              params.secretParams.customerEphemeralKeySecret,
          testEnv: params.secretParams.test,
        ),
      );

      setViewState(ViewState.idle);

      switch (paymentResult) {
        case PaymentResult.completed:
          analyticsService.logEvent(
            event: AnalyticEvent.stripePaymentSuccessful(
              bundleCode: bundle?.bundleCode ?? "",
              bundleName: bundle?.bundleName ?? "",
              user: analyticsUserId,
              orderId: params.idParams.orderID,
            ),
          );
          _navigateToLoading(
            params.idParams.orderID,
            params.secretParams.bearerToken,
          );

        case PaymentResult.canceled:
          cancelOrder(orderID: params.idParams.orderID);

        case PaymentResult.otpRequested:
          //must send api for request otp , not implemented from backend
          bool result = await locator<NavigationService>().navigateTo(
            VerifyPurchaseView.routeName,
            arguments: VerifyPurchaseViewArgs(
              iccid: "",
              orderID: params.idParams.orderID,
            ),
            preventDuplicates: false,
          );
          debugPrint("result: $result");
          if (result) {
            _navigateToLoading(
              params.idParams.orderID,
              params.secretParams.bearerToken,
            );
          } else {
            cancelOrder(orderID: params.idParams.orderID);
          }
      }
    } on Exception catch (e) {
      showToast(
        e.toString().replaceAll("Exception:", ""),
      );
      setViewState(ViewState.idle);
      unawaited(cancelOrder(orderID: params.idParams.orderID));
      return;
    }
  }

  Future<void> showTermsSheet() async {
    SheetResponse<EmptyBottomSheetResponse>? response =
        await bottomSheetService.showCustomSheet(
      variant: BottomSheetType.termsCondition,
      isScrollControlled: true,
      enableDrag: false,
    );
    if (response?.confirmed ?? false) {
      _isTermsChecked = true;
      _validateForm();
    }
  }

  Future<void> _navigateToLoading(String orderID, String? bearerToken) async {
    // A paid order after a temporary validation failure did not use the code.
    unawaited(_removeMatchingSavedCode(_promoCode));

    String utm = localStorageService.getString(LocalStorageKeys.utm) ?? "";
    analyticsService.logEvent(
      event: AnalyticEvent.buySuccess(
        utm: utm,
        platform: Platform.isAndroid ? "Android" : "iOS",
        amount: bundle?.priceDisplay ?? "",
        currency: bundle?.currencyCode ?? "",
      ),
    );

    locator.resetLazySingleton(instance: locator<PurchaseLoadingViewModel>());
    navigationService.navigateTo(
      preventDuplicates: false,
      PurchaseLoadingView.routeName,
      arguments: PurchaseLoadingViewData(
        orderID: orderID,
        bearerToken: bearerToken,
      ),
    );
  }

  //#endregion

  //#region Apis
  Future<String?> _getTemporaryToken() async {
    setViewState(ViewState.busy);
    Resource<AuthResponseModel?> response = await tmpLoginUseCase.execute(
      TmpLoginParams(
        email:
            (emailErrorMessage == "" && _emailController.text.trim().isNotEmpty)
                ? _emailController.text.trim()
                : null,
        phone: _isValidPhoneNumber
            ? "+${phoneController.value?.countryCode}${phoneController.value?.nsn}"
            : null,
      ),
    );
    setViewState(ViewState.idle);
    String? token;

    switch (response.resourceType) {
      case ResourceType.success:
        if (response.data == null) {
          handleError(response);
        } else {
          token = response.data?.accessToken;
        }
      case ResourceType.error:
        handleError(response);
      case ResourceType.loading:
    }

    return token;
  }

  Future<bool> _checkIfBundleExists() async {
    setViewState(ViewState.busy);
    bool bundleExists = false;
    Resource<BundleExistsResponse?> response = await getBundleExistsUseCase
        .execute(BundleExistsParams(code: bundle?.bundleCode ?? ""));

    handleResponse(
      response,
      onSuccess: (Resource<BundleExistsResponse?> result) async {
        if (result.data == null) {
          handleError(response);
          return;
        }
        bundleExists = result.data?.exists ?? false;
      },
      onFailure: (Resource<BundleExistsResponse?> result) async {},
    );
    setViewState(ViewState.idle);
    return bundleExists;
  }

  // Currency conversion can change fractions of a cent without changing
  // either the amount shown to the customer or the amount to be paid.
  bool _sameAmount(
    BundleResponseModel? previous,
    BundleResponseModel? next,
  ) {
    final String? displayed = previous?.priceDisplay;
    return previous?.price == next?.price ||
        (displayed != null &&
            displayed.isNotEmpty &&
            displayed == next?.priceDisplay &&
            previous?.price?.toStringAsFixed(2) ==
                next?.price?.toStringAsFixed(2));
  }

  void _showCodeRejection(String code, String? message, GeneralError? error) {
    if (error?.details?["invalidSavedCode"] == true &&
        _unappliedSavedCode == code) {
      _forgetSavedCode();
    }
    _promoRevision++;
    _promoCountries = null;
    isPromoCodeExpanded = true;
    updatePromoCodeView(
      message: (message?.trim().isNotEmpty ?? false)
          ? message!
          : LocaleKeys.promoCodeView_validationError.tr(),
      isEnabled: true,
      fieldColor: Colors.red,
    );
  }

  // Only the active picker may report an expired code or request another
  // validation. The selected plan changes only after the picker returns.
  Future<Resource<PromoPlan>> loadPromoPlan(
    CountryResponseModel country, [
    bool Function()? isCurrent,
  ]) async {
    final String code = _promoCodeController.text.trim().toUpperCase();
    final String? iso3 = country.iso3Code?.toUpperCase();
    final String? id = country.id;
    final int revision = _promoRevision;
    final Resource<PromoPlan> unavailable =
        Resource<PromoPlan>.error(LocaleKeys.promoCodeView_planError.tr());
    bool stillCurrent() =>
        !disposed &&
        revision == _promoRevision &&
        (_promoCountries?.contains(country) ?? false) &&
        (isCurrent?.call() ?? true);
    if (!stillCurrent() ||
        code.isEmpty ||
        iso3 == null ||
        id == null ||
        id.isEmpty) {
      return unavailable;
    }

    final Resource<List<BundleResponseModel>> plans =
        await GetBundlesByCountriesUseCase(locator()).execute(
      GetBundlesByCountriesParams(countryCodes: id, promoCandidates: true),
    );
    if (!stillCurrent() ||
        plans.resourceType != ResourceType.success ||
        plans.data == null) {
      return unavailable;
    }

    final Set<String> tried = <String>{};
    for (final BundleResponseModel original in plans.data!) {
      final double? regularPrice = original.price;
      if (regularPrice == null ||
          !regularPrice.isFinite ||
          regularPrice <= 0 ||
          !matchesPromoPlan(original, iso3) ||
          !tried.add(original.bundleCode!)) {
        continue;
      }
      if (!stillCurrent()) {
        return unavailable;
      }
      final Resource<BundleResponseModel?> result =
          await validatePromoCodeUseCase.execute(
        ValidatePromoCodeUseCaseParams(
          promoCode: code,
          bundleCode: original.bundleCode!,
        ),
      );
      if (!stillCurrent()) {
        return unavailable;
      }
      if (result.resourceType != ResourceType.success) {
        final GeneralError? error = result.error;
        // Never repeat an account rejection or a transport error for each plan.
        final Object? allowed = error?.details?["free1gbCountries"];
        if (error?.errorCode == 400 &&
            (error?.details?["bundleUnavailable"] == true ||
                (allowed is List && allowed.contains(iso3)))) {
          continue;
        }
        if (error?.errorCode == 400) {
          // No other destination can resolve a code or account rejection.
          _showCodeRejection(code, result.message, error);
          return Resource<PromoPlan>.error(promoCodeMessage, error: error);
        }
        return unavailable;
      }
      final BundleResponseModel? discounted = result.data;
      if (discounted == null ||
          discounted.price != 0 ||
          discounted.bundleCode != original.bundleCode ||
          !matchesPromoPlan(discounted, iso3)) {
        return unavailable;
      }
      return Resource<PromoPlan>.success(
        (
          country: country,
          original: original,
          discounted: discounted,
          code: code,
          revision: revision,
        ),
        message: null,
      );
    }
    // The catalog responded, but no plan qualified. Retrying a network
    // request is a different action from choosing another destination.
    return Resource<PromoPlan>.error(LocaleKeys.promoCodeView_noPlan.tr());
  }

  void applyPromoPlan(PromoPlan selection) {
    if (disposed ||
        isBusy ||
        !isUserLoggedIn ||
        selection.revision != _promoRevision ||
        _promoCountries?.contains(selection.country) != true ||
        _promoCodeController.text.trim().toUpperCase() != selection.code) {
      return;
    }
    _promoRevision++;
    region = null;
    countriesList = <CountriesRequestModel>[
      CountriesRequestModel(
        isoCode: selection.country.iso3Code,
        countryName: selection.country.country,
      ),
    ];
    tempBundle = selection.original;
    bundle = selection.discounted;
    _isSupplyConsentChecked = false;
    _unappliedSavedCode = null;
    _promoCode = selection.code;
    _promoCountries = null;
    updatePromoCodeView(
      message: LocaleKeys.promoCodeView_freeApplied.tr(),
      isEnabled: false,
      fieldColor: Colors.green,
    );
  }

  Future<void> validatePromoCode(
    String promoCode, {
    bool isReferral = false,
  }) async {
    // A second tap can arrive before Flutter draws the loading overlay.
    if (disposed || isBusy) {
      return;
    }
    final String normalizedCode = promoCode.trim().toUpperCase();
    _promoCountries = null;
    if (!promoCodeFieldEnabled) {
      final String? appliedCode = _promoCode;
      _promoRevision++;
      _promoCode = null;
      if (!_sameAmount(bundle, tempBundle) ||
          bundle?.currencyCode != tempBundle?.currencyCode) {
        _isSupplyConsentChecked = false;
      }
      bundle = tempBundle;
      _promoCodeController.clear();
      updatePromoCodeView(isEnabled: true);
      await _removeMatchingSavedCode(appliedCode);
      return;
    }

    final BundleResponseModel? requested = bundle;
    final String? bundleCode = requested?.bundleCode;
    if (normalizedCode.isEmpty || bundleCode == null || bundleCode.isEmpty) {
      return;
    }
    final int revision = ++_promoRevision;
    setViewState(ViewState.busy);
    try {
      final Resource<BundleResponseModel?> response =
          await validatePromoCodeUseCase.execute(
        ValidatePromoCodeUseCaseParams(
          promoCode: normalizedCode,
          bundleCode: bundleCode,
        ),
      );
      if (disposed ||
          revision != _promoRevision ||
          !identical(requested, bundle) ||
          (!isReferral &&
              _promoCodeController.text.trim().toUpperCase() !=
                  normalizedCode)) {
        return;
      }

      if (isReferral) {
        _promoCodeController.text = normalizedCode;
        _unappliedSavedCode = normalizedCode;
        isPromoCodeExpanded = true;
      }
      final BundleResponseModel? validated = response.data;
      final double? price = validated?.price;
      if (response.resourceType == ResourceType.success &&
          (validated?.bundleCode != bundleCode ||
              price == null ||
              !price.isFinite ||
              price < 0)) {
        updatePromoCodeView(
          message: LocaleKeys.promoCodeView_validationError.tr(),
          isEnabled: true,
          fieldColor: Colors.red,
        );
        return;
      }
      await handleResponse(
        response,
        onSuccess: (Resource<BundleResponseModel?> result) async {
          final bool reviewPrice =
              requested?.currencyCode != validated?.currencyCode ||
                  (price! > (requested?.price ?? 0) &&
                      !_sameAmount(requested, validated));
          if (reviewPrice) {
            _isSupplyConsentChecked = false;
          }
          bundle = result.data;
          _promoCode = normalizedCode;
          _unappliedSavedCode = null;
          updatePromoCodeView(
            message: reviewPrice
                ? LocaleKeys.promoCodeView_reviewPrice.tr()
                : result.message ?? "",
            isEnabled: false,
            fieldColor: Colors.green,
          );
        },
        onFailure: (Resource<BundleResponseModel?> result) async {
          _promoCode = null;
          final bool mismatch =
              result.error?.details?["free1gbCountries"] is List;
          // A timeout, pending claim or failed capacity check can also be a
          // 400. Only discard a saved code the API explicitly invalidated.
          if (result.error?.errorCode == 400 &&
              result.error?.details?["invalidSavedCode"] == true) {
            _showCodeRejection(normalizedCode, result.message, result.error);
            return;
          }
          _promoCountries = _resolvePromoCountries(result.error);
          final int? status = result.error?.errorCode;
          final bool retry = (mismatch && _promoCountries == null) ||
              (!mismatch && status != 400 && status != 429) ||
              (result.message?.trim().isEmpty ?? true);
          updatePromoCodeView(
            message: retry
                ? LocaleKeys.promoCodeView_validationError.tr()
                : result.message!,
            isEnabled: true,
            fieldColor: Colors.red,
          );
        },
      );
    } finally {
      if (!disposed) {
        setViewState(ViewState.idle);
      }
    }
  }

  Future<void> _removeMatchingSavedCode(String? code) async {
    if (code != null && code == _referralCode.trim().toUpperCase()) {
      await localStorageService.remove(LocalStorageKeys.referralCode);
    }
  }

//#endregion
}
