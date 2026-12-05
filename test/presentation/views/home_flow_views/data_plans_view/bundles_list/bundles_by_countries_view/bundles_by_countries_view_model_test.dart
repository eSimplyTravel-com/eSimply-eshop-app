import "package:esim_open_source/domain/data/response/bundles/bundle_response_model.dart";
import "package:esim_open_source/domain/data/response/bundles/country_response_model.dart";
import "package:esim_open_source/domain/repository/api_bundles_repository.dart";
import "package:esim_open_source/domain/util/resource.dart";
import "package:esim_open_source/presentation/views/home_flow_views/data_plans_view/bundles_list/bundles_by_countries_view/bundles_by_countries_view_model.dart";
import "package:esim_open_source/presentation/views/home_flow_views/data_plans_view/bundles_list/navigation/esim_arguments.dart";
import "package:flutter_test/flutter_test.dart";
import "package:mockito/mockito.dart";

import "../../../../../../helpers/view_helper.dart";
import "../../../../../../helpers/view_model_helper.dart";
import "../../../../../../locator_test.dart";
import "../../../../../../locator_test.mocks.dart";

Future<void> main() async {
  await prepareTest();

  setUp(() async {
    await setupTest();
    onViewModelReadyMock(viewName: "BundlesByCountriesView");
  });

  tearDown(() async {
    await tearDownTest();
  });

  test("basic coverage", () async {
    final EsimArguments args =
        const EsimArguments(id: "1", name: "test", type: "region");
    final BundlesByCountriesViewModel vm = BundlesByCountriesViewModel(args);
    

    await vm.onModelReady();
    vm.getInitialAvailableCountries();
    await vm.fetchBundles("codes");
    vm..addAvailableCountries(CountryResponseModel(id: "1", country: "Test"))
    ..removeAvailableCountries(CountryResponseModel(id: "1", country: "Test"));
  });

  group("load error vs empty", () {
    const EsimArguments countryArgs =
        EsimArguments(id: "c1,c2", name: "", type: EsimArgumentType.country);

    test("successful empty response is not an error", () async {
      final BundlesByCountriesViewModel vm =
          BundlesByCountriesViewModel(countryArgs);
      await vm.fetchBundles("c1,c2");
      expect(vm.bundles, isEmpty);
      expect(vm.hasLoadError, isFalse);
    });

    test("failed fetch sets hasLoadError and retry refetches the same codes",
        () async {
      final MockApiBundlesRepository repo =
          locator<ApiBundlesRepository>() as MockApiBundlesRepository;
      when(repo.getBundlesByCountries(countryCodes: anyNamed("countryCodes")))
          .thenAnswer(
        (_) async => Resource<List<BundleResponseModel>>.error("offline"),
      );

      final BundlesByCountriesViewModel vm =
          BundlesByCountriesViewModel(countryArgs);
      await vm.fetchBundles("c1,c2");
      expect(vm.hasLoadError, isTrue);
      expect(vm.bundles, isEmpty);

      when(repo.getBundlesByCountries(countryCodes: anyNamed("countryCodes")))
          .thenAnswer(
        (_) async => Resource<List<BundleResponseModel>>.success(
          <BundleResponseModel>[BundleResponseModel(bundleName: "Plan")],
          message: "ok",
        ),
      );
      await vm.retry();

      expect(vm.hasLoadError, isFalse);
      expect(vm.bundles, hasLength(1));
      verify(repo.getBundlesByCountries(countryCodes: "c1,c2")).called(2);
    });
  });

  // Future<void> tearDown() async {
  //   await tearDownTest();
  // }
}
