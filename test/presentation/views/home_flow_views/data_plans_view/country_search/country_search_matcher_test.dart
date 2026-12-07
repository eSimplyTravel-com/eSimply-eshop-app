import "package:esim_open_source/domain/data/response/bundles/country_response_model.dart";
import "package:esim_open_source/presentation/views/home_flow_views/data_plans_view/country_search/country_search_aliases.dart";
import "package:esim_open_source/presentation/views/home_flow_views/data_plans_view/country_search/country_search_matcher.dart";
import "package:flutter_test/flutter_test.dart";

CountryResponseModel _c(
  String name,
  String iso2,
  String iso3, {
  String? alternative,
}) =>
    CountryResponseModel(
      id: iso3,
      country: name,
      countryCode: iso2,
      iso3Code: iso3,
      alternativeCountry: alternative,
    );

final List<CountryResponseModel> _countries = <CountryResponseModel>[
  _c("Australia", "AU", "AUS"),
  _c("Austria", "AT", "AUT"),
  _c("Croatia", "HR", "HRV"),
  _c("Denmark", "DK", "DNK"),
  _c("Germany", "DE", "DEU"),
  _c("Greece", "GR", "GRC"),
  _c("Italy", "IT", "ITA"),
  _c("Netherlands", "NL", "NLD"),
  _c("Norway", "NO", "NOR"),
  _c("Russia", "RU", "RUS"),
  _c("Spain", "ES", "ESP"),
  _c("Turkey", "TR", "TUR"),
  _c("United Arab Emirates", "AE", "ARE"),
  _c("United Kingdom", "GB", "GBR"),
  _c("United States", "US", "USA"),
  _c("Aland Islands", "AX", "ALA", alternative: "Finland"),
];

List<String> _iso3s(List<CountryResponseModel> list) =>
    list.map((CountryResponseModel c) => c.iso3Code!).toList();

void main() {
  final CountrySearchMatcher matcher = CountrySearchMatcher();
  List<String> search(String q) => _iso3s(matcher.filter(_countries, q));

  group("CountrySearchMatcher", () {
    test("empty or whitespace query returns everything in order", () {
      expect(search(""), _iso3s(_countries));
      expect(search("   "), _iso3s(_countries));
    });

    test("English name still matches by substring, case-insensitive", () {
      expect(search("ital"), <String>["ITA"]);
      expect(search("NORWAY"), <String>["NOR"]);
      expect(search("kingdom"), <String>["GBR"]);
    });

    test("alternative_country field is searched", () {
      expect(search("finland"), contains("ALA"));
    });

    test("ISO2 and ISO3 codes match exactly, case-insensitive", () {
      expect(search("gb").first, "GBR");
      expect(search("GBR").first, "GBR");
      expect(search("De").first, "DEU");
      expect(search("deu").first, "DEU");
      // "U.S." folds to "us" for the code check
      expect(search("U.S.").first, "USA");
    });

    test("codes are exact only: 'us' ranks USA first, never via a code prefix",
        () {
      final List<String> hits = search("us");
      expect(hits.first, "USA");
      // Russia/Australia/Austria still appear through the name-contains rule
      // (pre-existing behaviour), but after the exact hit.
      expect(hits, containsAll(<String>["RUS", "AUS", "AUT"]));
      expect(search("ru").first, "RUS");
      // partial or overlong codes are not code matches
      final CountryResponseModel japan = _c("Japan", "JP", "JPN");
      expect(matcher.matches(japan, "j"), isTrue, reason: "name contains j");
      expect(matcher.matches(japan, "jpx"), isFalse);
      expect(matcher.matches(japan, "jpnx"), isFalse);
      expect(matcher.matches(japan, "pn"), isFalse);
    });

    test("English aliases map to the right country", () {
      expect(search("UK"), <String>["GBR"]);
      expect(search("u.k."), <String>["GBR"]);
      expect(search("Britain"), <String>["GBR"]);
      expect(search("great britain"), <String>["GBR"]);
      expect(search("England"), <String>["GBR"]);
      expect(search("Scotland"), <String>["GBR"]);
      expect(search("wales"), <String>["GBR"]);
      expect(search("America").first, "USA");
      expect(search("Holland"), <String>["NLD"]);
      expect(search("UAE"), <String>["ARE"]);
      expect(search("emirates"), <String>["ARE"]);
    });

    test("native names match, with or without diacritics", () {
      expect(search("Deutschland"), <String>["DEU"]);
      expect(search("España"), <String>["ESP"]);
      expect(search("espana"), <String>["ESP"]);
      expect(search("Norge"), <String>["NOR"]);
      expect(search("Italia"), <String>["ITA"]);
      expect(search("Ελλάδα"), <String>["GRC"]);
      expect(search("hellas"), <String>["GRC"]);
      expect(search("Hrvatska"), <String>["HRV"]);
      expect(search("Danmark"), <String>["DNK"]);
      expect(search("Nederland"), <String>["NLD"]);
      expect(search("Österreich"), <String>["AUT"]);
      expect(search("osterreich"), <String>["AUT"]);
      expect(search("Türkiye"), <String>["TUR"]);
      expect(search("turkiye"), <String>["TUR"]);
    });

    test("cruise ports map to their country", () {
      expect(search("Piraeus"), <String>["GRC"]);
      expect(search("santorini"), <String>["GRC"]);
      expect(search("Barcelona"), <String>["ESP"]);
      expect(search("Civitavecchia"), <String>["ITA"]);
      expect(search("rome"), <String>["ITA"]);
      expect(search("Southampton"), <String>["GBR"]);
      expect(search("Geirangerfjord"), <String>["NOR"]);
      expect(search("Copenhagen"), <String>["DNK"]);
      expect(search("Dubrovnik"), <String>["HRV"]);
      expect(search("Dubai"), <String>["ARE"]);
      expect(search("Abu Dhabi"), <String>["ARE"]);
      expect(search("Fort Lauderdale"), <String>["USA"]);
      expect(search("Juneau"), <String>["USA"]);
      expect(search("Kuşadası"), <String>["TUR"]);
      expect(search("kusadasi"), <String>["TUR"]);
    });

    test("alias prefixes work from 3 characters", () {
      expect(search("santor"), <String>["GRC"]);
      expect(search("pir"), <String>["GRC"]);
      // 2 characters: no alias-prefix matching
      expect(search("pi"), isNot(contains("GRC")));
    });

    test("alias pointing at a country missing from the data yields nothing",
        () {
      // VIR (US Virgin Islands) is not in the test data
      expect(search("St Thomas"), isEmpty);
      expect(search("st. thomas"), isEmpty);
      // MLT not in data either
      expect(search("Valletta"), isEmpty);
    });

    test("no false positives for unrelated text", () {
      expect(search("xyzzy"), isEmpty);
      expect(search("zz"), isEmpty);
    });

    test("every alias target is a 3-letter upper-case code", () {
      for (final MapEntry<String, String> e in countrySearchAliases.entries) {
        expect(
          RegExp(r"^[A-Z]{3}$").hasMatch(e.value),
          isTrue,
          reason: "${e.key} -> ${e.value}",
        );
      }
    });
  });

  group("buildPopularDestinations", () {
    test("uses the fixed order USA, ESP, ITA, GRC, NOR, GBR, TUR, ARE", () {
      expect(
        _iso3s(buildPopularDestinations(_countries)),
        <String>["USA", "ESP", "ITA", "GRC", "NOR", "GBR", "TUR", "ARE"],
      );
    });

    test("skips codes missing from the data and keeps the order", () {
      final List<CountryResponseModel> partial = _countries
          .where(
            (CountryResponseModel c) =>
                !<String>{"ESP", "GBR", "ARE"}.contains(c.iso3Code),
          )
          .toList();
      expect(
        _iso3s(buildPopularDestinations(partial)),
        <String>["USA", "ITA", "GRC", "NOR", "TUR"],
      );
    });

    test("empty data gives an empty list", () {
      expect(buildPopularDestinations(<CountryResponseModel>[]), isEmpty);
    });

    test("matches ISO3 case-insensitively and ignores duplicates", () {
      final List<CountryResponseModel> data = <CountryResponseModel>[
        _c("Norway", "NO", "nor"),
        _c("Norway (dup)", "NO", "NOR"),
      ];
      final List<CountryResponseModel> popular = buildPopularDestinations(data);
      expect(popular, hasLength(1));
      expect(popular.single.country, "Norway");
    });
  });
}
