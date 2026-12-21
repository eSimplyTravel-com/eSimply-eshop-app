import "dart:async";

import "package:esim_open_source/domain/data/response/bundles/bundle_response_model.dart";
import "package:esim_open_source/domain/repository/api_bundles_repository.dart";
import "package:esim_open_source/domain/use_case/base_use_case.dart";
import "package:esim_open_source/domain/util/resource.dart";

class GetBundlesByCountriesParams {
  GetBundlesByCountriesParams({
    required this.countryCodes,
    this.promoCandidates = false,
  });

  final String countryCodes;
  final bool promoCandidates;
}

class GetBundlesByCountriesUseCase
    implements
        UseCase<Resource<List<BundleResponseModel>>,
            GetBundlesByCountriesParams> {
  GetBundlesByCountriesUseCase(this.repository);

  final ApiBundlesRepository repository;

  @override
  FutureOr<Resource<List<BundleResponseModel>>> execute(
    GetBundlesByCountriesParams params,
  ) async {
    return await repository.getBundlesByCountries(
      countryCodes: params.countryCodes,
      promoCandidates: params.promoCandidates,
    );
  }
}
