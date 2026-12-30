import Foundation

@MainActor
struct CountryCatalog {

    let countriesByCode: [String: Country]

    let geometriesByCode: [String: [CountryGeometry]]

    // MARK: - Loading

    static func load() throws -> CountryCatalog {

        let countries = try CountriesListParser
            .loadCountries()

        let geometries = try CountryGeometryLoader.shared
            .loadCountries()

        let countriesByCode = Dictionary(
            uniqueKeysWithValues: countries.map {
                ($0.code.uppercased(), $0)
            }
        )

        var geometriesByCode: [String: [CountryGeometry]] = [:]

        for geometry in geometries {

            guard let code = mapCode(for: geometry) else {
                continue
            }

            geometriesByCode[code, default: []]
                .append(geometry)
        }

        return CountryCatalog(
            countriesByCode: countriesByCode,
            geometriesByCode: geometriesByCode
        )
    }

    // MARK: - Country Lookup

    func country(for code: String) -> Country? {

        countriesByCode[code.uppercased()]
    }

    // MARK: - Geometry Lookup

    func geometries(for code: String) -> [CountryGeometry] {

        geometriesByCode[code.uppercased()] ?? []
    }

    // MARK: - Code Normalization

    private static func mapCode(
        for geometry: CountryGeometry
    ) -> String? {

        let code = geometry.sourceAlpha2.uppercased()

        if code == "CN-TW" {
            return "TW"
        }

        if geometry.name == "Kosovo" {
            return "XK"
        }

        guard code.utf8.count == 2,
              code.utf8.allSatisfy({
                  (65...90).contains($0)
              })
        else {
            return nil
        }

        return code
    }
}
