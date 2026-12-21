import "package:esim_open_source/domain/data/response/bundles/bundle_response_model.dart";
import "package:esim_open_source/domain/data/response/bundles/country_response_model.dart";

/// Keep both prices so removing the code restores the selected country's plan.
typedef PromoPlan = ({
  CountryResponseModel country,
  BundleResponseModel original,
  BundleResponseModel discounted,
  String code,
  int revision,
});

// Match the free-1gb policy's data units. The server still validates the offer.
final RegExp _size = RegExp(
  r"^\s*([0-9]+(?:[.,][0-9]+)?)\s*(GB|MB)\b",
  caseSensitive: false,
);

bool matchesPromoPlan(BundleResponseModel plan, String iso3) {
  if (plan.bundleCode?.isNotEmpty != true ||
      plan.bundleCategory?.type != "COUNTRY" ||
      (plan.unlimited ?? false) ||
      plan.countCountries != 1 ||
      plan.countries?.singleOrNull?.iso3Code?.toUpperCase() != iso3) {
    return false;
  }
  final RegExpMatch? match = _size.firstMatch(plan.gprsLimitDisplay ?? "");
  if (match == null) {
    return false;
  }
  final double? amount = double.tryParse(match[1]!.replaceAll(",", "."));
  return match[2]!.toUpperCase() == "GB"
      ? amount == 1
      : amount == 1000 || amount == 1024;
}
