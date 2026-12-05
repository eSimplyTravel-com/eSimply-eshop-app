import "package:esim_open_source/domain/data/response/bundles/bundle_response_model.dart";
import "package:esim_open_source/domain/repository/api_bundles_repository.dart";
import "package:esim_open_source/domain/util/resource.dart";
import "package:esim_open_source/presentation/views/home_flow_views/data_plans_view/bundles_list/bundles_by_countries_view/bundles_by_countries_view.dart";
import "package:esim_open_source/presentation/views/home_flow_views/data_plans_view/bundles_list/bundles_by_countries_view/bundles_by_countries_view_model.dart";
import "package:esim_open_source/presentation/views/home_flow_views/data_plans_view/bundles_list/navigation/esim_arguments.dart";
import "package:esim_open_source/translations/locale_keys.g.dart";
import "package:flutter/foundation.dart";
import "package:flutter_test/flutter_test.dart";
import "package:mockito/mockito.dart";

import "../../../../../../helpers/view_helper.dart";
import "../../../../../../helpers/view_model_helper.dart";
import "../../../../../../locator_test.dart";
import "../../../../../../locator_test.mocks.dart";

void main() async {
  await prepareTest();

  setUp(() async {
    await setupTest();
    onViewModelReadyMock(viewName: "BundlesByCountriesView");
  });

  tearDown(() async {
    await tearDownTest();
  });

  tearDownAll(() async {
    await tearDownAllTest();
  });

  testWidgets("renders basic structure", (WidgetTester tester) async {
    final EsimArguments args =
        const EsimArguments(id: "1", name: "test", type: "region");
    final BundlesByCountriesViewModel vm = BundlesByCountriesViewModel(args);

    final BundlesByCountriesView view = BundlesByCountriesView(
      viewModel: vm,
      onBundleSelected: (BundleResponseModel bundle) {},
      horizontalPadding: 10,
    );

    await tester.pumpWidget(
      createTestableWidget(
        view,
      ),
    );

    await tester.pump();
  });

  testWidgets("renders basic structure with empty bundles",
      (WidgetTester tester) async {
    final EsimArguments args =
        const EsimArguments(id: "1", name: "test", type: "region");
    final BundlesByCountriesViewModel vm = BundlesByCountriesViewModel(args);

    final BundlesByCountriesView view = BundlesByCountriesView(
      viewModel: vm,
      onBundleSelected: (BundleResponseModel bundle) {},
      horizontalPadding: 10,
    );

    await tester.pumpWidget(
      createTestableWidget(
        view,
      ),
    );

    await tester.pump();
  });

  testWidgets("failed load shows the error text and Retry, not the empty text",
      (WidgetTester tester) async {
    final MockApiBundlesRepository repo =
        locator<ApiBundlesRepository>() as MockApiBundlesRepository;
    when(repo.getBundlesByRegion(regionCode: anyNamed("regionCode")))
        .thenAnswer(
      (_) async => Resource<List<BundleResponseModel>>.error("offline"),
    );
    const EsimArguments args =
        EsimArguments(id: "eu", name: "Europe", type: EsimArgumentType.region);
    final BundlesByCountriesViewModel vm = BundlesByCountriesViewModel(args);

    await tester.pumpWidget(
      createTestableWidget(
        BundlesByCountriesView(
          viewModel: vm,
          onBundleSelected: (BundleResponseModel bundle) {},
          horizontalPadding: 10,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    // translations are not loaded in widget tests, so tr() yields the key
    expect(vm.hasLoadError, isTrue);
    expect(find.text(LocaleKeys.bundleDetails_loadErrorText), findsOneWidget);
    expect(find.text(LocaleKeys.bundleDetails_emptyText), findsNothing);

    when(repo.getBundlesByRegion(regionCode: anyNamed("regionCode")))
        .thenAnswer(
      (_) async => Resource<List<BundleResponseModel>>.success(
        <BundleResponseModel>[],
        message: "ok",
      ),
    );
    await tester.tap(find.text(LocaleKeys.bundleDetails_retryButton));
    await tester.pump();
    await tester.pump();

    verify(repo.getBundlesByRegion(regionCode: "eu")).called(2);
    expect(find.text(LocaleKeys.bundleDetails_loadErrorText), findsNothing);
    expect(find.text(LocaleKeys.bundleDetails_emptyText), findsOneWidget);
  });

  test("debug properties coverage", () {
    final EsimArguments args =
        const EsimArguments(id: "1", name: "test", type: "region");
    final BundlesByCountriesViewModel vm = BundlesByCountriesViewModel(args);

    final BundlesByCountriesView view = BundlesByCountriesView(
      viewModel: vm,
      onBundleSelected: (BundleResponseModel bundle) {},
      horizontalPadding: 10,
    );

    final DiagnosticPropertiesBuilder builder = DiagnosticPropertiesBuilder();
    view.debugFillProperties(builder);
  });
}
