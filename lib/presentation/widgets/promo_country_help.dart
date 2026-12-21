import "package:easy_localization/easy_localization.dart"
    show StringTranslateExtension;
import "package:esim_open_source/domain/data/response/bundles/bundle_response_model.dart";
import "package:esim_open_source/domain/data/response/bundles/country_response_model.dart";
import "package:esim_open_source/domain/util/resource.dart";
import "package:esim_open_source/presentation/models/promo_plan.dart";
import "package:esim_open_source/presentation/shared/shared_styles.dart";
import "package:esim_open_source/presentation/views/home_flow_views/data_plans_view/country_search/country_search_matcher.dart";
import "package:esim_open_source/translations/locale_keys.g.dart";
import "package:flutter/foundation.dart";
import "package:flutter/material.dart";

typedef LoadPromoPlan = Future<Resource<PromoPlan>> Function(
  CountryResponseModel,
  bool Function(),
);

class PromoCountryHelp extends StatelessWidget {
  const PromoCountryHelp({
    required this.countries,
    required this.coveredCountries,
    required this.plan,
    required this.loadPlan,
    required this.onSelected,
    super.key,
  });

  final List<CountryResponseModel> countries;
  final Set<String> coveredCountries;
  final BundleResponseModel? plan;
  final LoadPromoPlan loadPlan;
  final ValueChanged<PromoPlan> onSelected;

  String get _explanation {
    final CountryResponseModel? destination = plan?.countries?.singleOrNull;
    final String? code = destination?.iso3Code?.toUpperCase();
    final String? name = destination?.country;
    if (plan?.bundleCategory?.type != "COUNTRY" ||
        code == null ||
        name == null ||
        name.isEmpty) {
      return LocaleKeys.promoCodeView_singleCountry.tr();
    }
    final bool included = coveredCountries.contains(code);
    final bool selectable = countries.any(
      (CountryResponseModel item) => item.iso3Code?.toUpperCase() == code,
    );
    if (included && !selectable) {
      return LocaleKeys.promoCodeView_missingCountry.tr(
        namedArgs: <String, String>{"country": name},
      );
    }
    if (included && matchesPromoPlan(plan!, code)) {
      return LocaleKeys.promoCodeView_otherPlan.tr();
    }
    return (included
            ? LocaleKeys.promoCodeView_changeSize
            : LocaleKeys.promoCodeView_changeCountry)
        .tr(
      namedArgs: <String, String>{"country": name},
    );
  }

  @override
  Widget build(BuildContext context) {
    final Color ink = mainDarkTextColor(context: context);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            liveRegion: true,
            child: Text(
              _explanation,
              style: captionOneNormalTextStyle(
                context: context,
                fontColor: ink,
              ),
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: ink,
              side: BorderSide(color: ink),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
            onPressed: () async {
              FocusScope.of(context).unfocus();
              final PromoPlan? selection =
                  await showModalBottomSheet<PromoPlan>(
                context: context,
                isScrollControlled: true,
                useSafeArea: true,
                backgroundColor: whiteBackGroundColor(context: context),
                builder: (BuildContext context) =>
                    _CountrySheet(countries, loadPlan),
              );
              if (context.mounted && selection != null) {
                onSelected(selection);
              }
            },
            child: Text(
              LocaleKeys.promoCodeView_seeCountries.tr(),
              textAlign: TextAlign.center,
              style:
                  captionOneMediumTextStyle(context: context, fontColor: ink),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IterableProperty<CountryResponseModel>("countries", countries))
      ..add(IterableProperty<String>("coveredCountries", coveredCountries))
      ..add(DiagnosticsProperty<BundleResponseModel>("plan", plan))
      ..add(ObjectFlagProperty<LoadPromoPlan>.has("loadPlan", loadPlan))
      ..add(
        ObjectFlagProperty<ValueChanged<PromoPlan>>.has(
          "onSelected",
          onSelected,
        ),
      );
  }
}

class _CountrySheet extends StatefulWidget {
  const _CountrySheet(this.countries, this.loadPlan);

  final LoadPromoPlan loadPlan;

  final List<CountryResponseModel> countries;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IterableProperty<CountryResponseModel>("countries", countries))
      ..add(ObjectFlagProperty<LoadPromoPlan>.has("loadPlan", loadPlan));
  }

  @override
  State<_CountrySheet> createState() => _CountrySheetState();
}

class _CountrySheetState extends State<_CountrySheet> {
  final CountrySearchMatcher _matcher = CountrySearchMatcher();
  String _query = "";
  CountryResponseModel? _loading;
  CountryResponseModel? _failed;
  String? _error;

  Future<void> _select(CountryResponseModel country) async {
    if (_loading != null) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = country;
      _failed = null;
    });
    Resource<PromoPlan>? result;
    try {
      final ModalRoute<Object?>? route = ModalRoute.of(context);
      result = await widget.loadPlan(
        country,
        () => mounted && (route?.isCurrent ?? false),
      );
    } on Exception {
      // A transport failure can be retried without losing the search.
    }
    if (!mounted) {
      return;
    }
    if (ModalRoute.of(context)?.isCurrent != true) {
      setState(() => _loading = null);
      return;
    }
    if (result?.error?.details?["invalidSavedCode"] == true) {
      Navigator.of(context).pop();
      return;
    }
    if (result?.resourceType == ResourceType.success && result?.data != null) {
      Navigator.of(context).pop(result!.data);
      return;
    }
    setState(() {
      _loading = null;
      _failed = country;
      _error = result?.message ?? LocaleKeys.promoCodeView_planError.tr();
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<CountryResponseModel> matches =
        _matcher.filter(widget.countries, _query);
    final Color ink = mainDarkTextColor(context: context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: 0.88,
        child: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        LocaleKeys.promoCodeView_countriesTitle.tr(),
                        style: headerFourMediumTextStyle(
                          context: context,
                          fontColor: ink,
                        ),
                      ),
                    ),
                  ),
                  const CloseButton(),
                ],
              ),
              Text(
                LocaleKeys.promoCodeView_chooseCountry.tr(),
                style: captionOneNormalTextStyle(
                  context: context,
                  fontColor: ink,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                readOnly: _loading != null,
                onChanged: (String query) => setState(() => _query = query),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: LocaleKeys.phoneInput_countryPlaceHolder.tr(),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              if (matches.isEmpty)
                Text(
                  LocaleKeys.promoCodeView_noMatches.tr(),
                  style: bodyNormalTextStyle(context: context, fontColor: ink),
                ),
              for (final CountryResponseModel country in matches)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  enabled: _loading == null,
                  onTap: () => _select(country),
                  title: Text(
                    country.country!,
                    style:
                        bodyNormalTextStyle(context: context, fontColor: ink),
                  ),
                  subtitle: _failed == country
                      ? Semantics(
                          liveRegion: true,
                          child: Text(_error!),
                        )
                      : null,
                  trailing: _loading == country
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.chevron_right),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
