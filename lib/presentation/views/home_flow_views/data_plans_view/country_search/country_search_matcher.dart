import "package:esim_open_source/domain/data/response/bundles/country_response_model.dart";
import "package:esim_open_source/presentation/extensions/helper_extensions.dart";
import "package:esim_open_source/presentation/views/home_flow_views/data_plans_view/country_search/country_search_aliases.dart";

/// Country search for the On Land list.
///
/// A country matches a query when any of these hold (after [foldForSearch]):
/// * its English name or `alternative_country` CONTAINS the query (the
///   pre-1.0.6 behaviour, so typing letter by letter keeps narrowing);
/// * the query EQUALS its ISO2 or ISO3 code. Codes are exact-only on purpose:
///   "us" finds the USA by code, but the code rule never makes "us" match
///   Russia. (Russia still appears for "us" through the name-contains rule, as
///   it did before; exact hits are ranked first, so the USA is on top.)
/// * the query equals an alias in [countrySearchAliases] pointing at its ISO3,
///   or — once the query is 3+ characters — is a prefix of such an alias, so
///   "santor" already finds Greece.
class CountrySearchMatcher {
  CountrySearchMatcher({Map<String, String> aliases = countrySearchAliases})
      : _aliases = <MapEntry<String, String>>[
          for (final MapEntry<String, String> entry in aliases.entries)
            MapEntry<String, String>(
              foldForSearch(entry.key),
              entry.value.toUpperCase(),
            ),
        ];

  final List<MapEntry<String, String>> _aliases;

  static const int _minAliasPrefixLength = 3;

  // Letters the shared normalizeString helper leaves alone but that people
  // type in the native names/ports we alias (Kuşadası, Ísafjörður, Straße …).
  static const Map<String, String> _extraFolds = <String, String>{
    "ı": "i",
    "̇": "", // combining dot left behind by lower-casing "İ"
    "ş": "s",
    "ğ": "g",
    "ß": "ss",
    "æ": "ae",
    "œ": "oe",
    "ð": "d",
    "þ": "th",
    "ł": "l",
    "ő": "o",
    "ű": "u",
    "ř": "r",
    "ě": "e",
    "ů": "u",
  };

  /// Lower-cases, strips diacritics via the app's `normalizeString` helper,
  /// folds a few extra letters, and turns punctuation into single spaces so
  /// "U.K." and "uk", or "St. Thomas" and "st thomas", compare equal.
  static String foldForSearch(String input) {
    String folded = input.trim().normalizeString;
    _extraFolds.forEach((String from, String to) {
      folded = folded.replaceAll(from, to);
    });
    return folded
        .replaceAll(RegExp(r"[.,'’\-_/()]"), " ")
        .replaceAll(RegExp(r"\s+"), " ")
        .trim();
  }

  /// Folded query with all spaces removed, used for code comparison so that
  /// "U.S." still compares as "us".
  static String _compact(String folded) => folded.replaceAll(" ", "");

  Set<String> _aliasTargets(String query) {
    final Set<String> targets = <String>{};
    for (final MapEntry<String, String> alias in _aliases) {
      if (alias.key == query ||
          (query.length >= _minAliasPrefixLength &&
              alias.key.startsWith(query))) {
        targets.add(alias.value);
      }
    }
    return targets;
  }

  Set<String> _exactAliasTargets(String query) => <String>{
        for (final MapEntry<String, String> alias in _aliases)
          if (alias.key == query) alias.value,
      };

  bool _isCodeMatch(CountryResponseModel country, String compactQuery) {
    if (compactQuery.length < 2 || compactQuery.length > 3) {
      return false;
    }
    return compactQuery == (country.iso3Code ?? "").toLowerCase() ||
        compactQuery == (country.countryCode ?? "").toLowerCase();
  }

  /// Whether [country] matches [rawQuery]. An empty query matches everything.
  bool matches(CountryResponseModel country, String rawQuery) {
    final String query = foldForSearch(rawQuery);
    if (query.isEmpty) {
      return true;
    }
    return _matches(country, query, _aliasTargets(query));
  }

  bool _matches(
    CountryResponseModel country,
    String query,
    Set<String> aliasTargets,
  ) {
    if (foldForSearch(country.country ?? "").contains(query)) {
      return true;
    }
    if (foldForSearch(country.alternativeCountry ?? "").contains(query)) {
      return true;
    }
    if (_isCodeMatch(country, _compact(query))) {
      return true;
    }
    final String iso3 = (country.iso3Code ?? "").toUpperCase();
    return iso3.isNotEmpty && aliasTargets.contains(iso3);
  }

  /// Countries matching [rawQuery], keeping the input order except that exact
  /// hits (full name, ISO code or alias typed in full) are moved to the top.
  List<CountryResponseModel> filter(
    List<CountryResponseModel> countries,
    String rawQuery,
  ) {
    final String query = foldForSearch(rawQuery);
    if (query.isEmpty) {
      return List<CountryResponseModel>.from(countries);
    }
    final Set<String> aliasTargets = _aliasTargets(query);
    final Set<String> exactAliasTargets = _exactAliasTargets(query);
    final String compactQuery = _compact(query);

    final List<CountryResponseModel> exact = <CountryResponseModel>[];
    final List<CountryResponseModel> rest = <CountryResponseModel>[];
    for (final CountryResponseModel country in countries) {
      if (!_matches(country, query, aliasTargets)) {
        continue;
      }
      final bool isExact = foldForSearch(country.country ?? "") == query ||
          _isCodeMatch(country, compactQuery) ||
          exactAliasTargets.contains((country.iso3Code ?? "").toUpperCase());
      (isExact ? exact : rest).add(country);
    }
    return <CountryResponseModel>[...exact, ...rest];
  }
}

/// The "Popular destinations" block: countries from [countries] whose ISO3 is
/// in [order], in that order. Codes not present in [countries] are skipped.
List<CountryResponseModel> buildPopularDestinations(
  List<CountryResponseModel> countries, {
  List<String> order = popularDestinationIso3Codes,
}) {
  final Map<String, CountryResponseModel> byIso3 =
      <String, CountryResponseModel>{};
  for (final CountryResponseModel country in countries) {
    final String iso3 = (country.iso3Code ?? "").toUpperCase();
    if (iso3.isNotEmpty) {
      byIso3.putIfAbsent(iso3, () => country);
    }
  }
  return <CountryResponseModel>[
    for (final String code in order)
      if (byIso3[code.toUpperCase()] != null) byIso3[code.toUpperCase()]!,
  ];
}
