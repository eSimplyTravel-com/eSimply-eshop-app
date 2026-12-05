import "package:easy_localization/easy_localization.dart";
import "package:esim_open_source/core/presentation/util/flag_util.dart";
import "package:esim_open_source/domain/data/response/bundles/country_response_model.dart";
import "package:esim_open_source/presentation/shared/shared_styles.dart";
import "package:esim_open_source/presentation/shared/ui_helpers.dart";
import "package:esim_open_source/presentation/views/home_flow_views/data_plans_view/data_plans_components/country_region_view.dart";
import "package:esim_open_source/presentation/widgets/padding_widget.dart";
import "package:esim_open_source/translations/locale_keys.g.dart";
import "package:flutter/foundation.dart";
import "package:flutter/material.dart";

class CountriesList extends StatelessWidget {
  const CountriesList({
    required this.countries,
    required this.showShimmer,
    required this.onCountryTap,
    this.lastItemBottomPadding = 0,
    this.popularCountries = const <CountryResponseModel>[],
    this.showSectionHeaders = false,
    this.isSearchActive = false,
    super.key,
  });

  final bool showShimmer;
  final List<CountryResponseModel> countries;
  final void Function(CountryResponseModel selectedCountry) onCountryTap;
  final int lastItemBottomPadding;

  /// Shown above the full list under a "Popular destinations" heading.
  final List<CountryResponseModel> popularCountries;

  /// Adds the "Popular destinations" / "All countries" headings. Off while
  /// searching, when the list is a single flat set of results.
  final bool showSectionHeaders;

  /// Picks the no-match hint instead of the generic empty text.
  final bool isSearchActive;

  static const double _minRowHeight = 48;

  @override
  Widget build(BuildContext context) {
    if (countries.isEmpty) {
      return Center(
        child: PaddingWidget.applySymmetricPadding(
          horizontal: 15,
          child: Text(
            isSearchActive
                ? LocaleKeys.dataPlans_noSearchMatches.tr()
                : LocaleKeys.bundleDetails_emptyText.tr(),
            textAlign: TextAlign.center,
            style: captionOneNormalTextStyle(
              context: context,
              fontColor: emptyStateTextColor(context: context),
            ),
          ),
        ),
      );
    }

    // One flat list of entries: an optional heading, the popular rows, the
    // "All countries" heading, then every country. No A–Z grouping. Headings
    // stay hidden while the shimmer placeholders are showing.
    final bool withHeaders = showSectionHeaders && !showShimmer;
    final List<Object> entries = <Object>[
      if (withHeaders && popularCountries.isNotEmpty) ...<Object>[
        _SectionHeader(LocaleKeys.dataPlans_popularDestinations.tr()),
        ...popularCountries,
      ],
      if (withHeaders) _SectionHeader(LocaleKeys.dataPlans_allCountries.tr()),
      ...countries,
    ];
    final bool hasBottomSpacer = lastItemBottomPadding > 0;

    return ListView.separated(
      itemCount: entries.length + (hasBottomSpacer ? 1 : 0),
      // headings carry their own spacing
      separatorBuilder: (BuildContext context, int index) =>
          entries[index] is _SectionHeader ||
                  (index + 1 < entries.length &&
                      entries[index + 1] is _SectionHeader)
              ? const SizedBox.shrink()
              : verticalSpaceSmallMedium,
      itemBuilder: (BuildContext context, int index) {
        if (index == entries.length) {
          //reach the end
          return const SizedBox(height: 90);
        }
        final Object entry = entries[index];
        if (entry is _SectionHeader) {
          return entry;
        }
        final CountryResponseModel country = entry as CountryResponseModel;
        return PaddingWidget.applyPadding(
          top: index == 0 ? 15 : 0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _minRowHeight),
            child: CountryRegionView(
              title: country.country ?? "",
              type: BundleType.country,
              code: country.iso3Code ?? "",
              icon: country.icon ?? "",
              onTap: () => onCountryTap.call(country),
              showShimmer: showShimmer,
            ),
          ),
        );
      },
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        ObjectFlagProperty<
            void Function(CountryResponseModel selectedCountry)>.has(
          "onCountryTap",
          onCountryTap,
        ),
      )
      ..add(DiagnosticsProperty<bool>("showShimmer", showShimmer))
      ..add(IterableProperty<CountryResponseModel>("countries", countries))
      ..add(IntProperty("lastItemBottomPadding", lastItemBottomPadding))
      ..add(
        IterableProperty<CountryResponseModel>(
          "popularCountries",
          popularCountries,
        ),
      )
      ..add(DiagnosticsProperty<bool>("showSectionHeaders", showSectionHeaders))
      ..add(DiagnosticsProperty<bool>("isSearchActive", isSearchActive));
  }
}

/// Section heading in the countries list, exposed to screen readers as a
/// heading. Uses directional padding/alignment so it sits right in Arabic.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: 4,
          end: 4,
          top: 20,
          bottom: 10,
        ),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            title,
            style: captionOneMediumTextStyle(
              context: context,
              fontColor: secondaryTextColor(context: context),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(StringProperty("title", title));
  }
}
