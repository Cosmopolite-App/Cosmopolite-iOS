import Foundation
import MapKit

@MainActor
final class CountryGeometryLoader {

    static let shared = CountryGeometryLoader()

    private var cachedCountries: [CountryGeometry]?

    private init() {}

    // MARK: - Loading

    func loadCountries() throws -> [CountryGeometry] {

        if let cachedCountries {
            return cachedCountries
        }

        guard let url = Bundle.main.url(
            forResource: "countries",
            withExtension: "geojson"
        ) else {
            throw LoadingError.fileNotFound
        }

        let data = try Data(contentsOf: url)

        let decoder = MKGeoJSONDecoder()
        let objects = try decoder.decode(data)

        let propertiesDecoder = JSONDecoder()

        var countries: [CountryGeometry] = []

        for object in objects {

            guard let feature = object as? MKGeoJSONFeature else {
                continue
            }

            guard let propertiesData = feature.properties else {
                throw LoadingError.missingProperties
            }

            let properties = try propertiesDecoder.decode(
                CountryProperties.self,
                from: propertiesData
            )

            let overlays: [MKOverlay] = feature.geometry.compactMap {
                geometry in

                if let polygon = geometry as? MKPolygon {
                    return polygon
                }

                if let multiPolygon = geometry as? MKMultiPolygon {
                    return multiPolygon
                }

                return nil
            }

            guard !overlays.isEmpty else {
                continue
            }

            let country = CountryGeometry(
                id: makeIdentifier(for: properties),
                name: properties.name,
                sourceAlpha2: properties.alpha2,
                sourceAlpha3: properties.alpha3,
                overlays: overlays
            )

            countries.append(country)
        }

        cachedCountries = countries

        return countries
    }

    // MARK: - Identifier

    private func makeIdentifier(
        for properties: CountryProperties
    ) -> String {

        if !properties.alpha2.isEmpty,
           properties.alpha2 != "-99" {

            return properties.alpha2
        }

        return "territory:\(properties.name)"
    }

    // MARK: - GeoJSON Properties

    private struct CountryProperties: Decodable {

        let name: String
        let alpha2: String
        let alpha3: String

        enum CodingKeys: String, CodingKey {

            case name
            case alpha2 = "ISO3166-1-Alpha-2"
            case alpha3 = "ISO3166-1-Alpha-3"
        }
    }

    // MARK: - Errors

    enum LoadingError: LocalizedError {

        case fileNotFound
        case missingProperties

        var errorDescription: String? {

            switch self {

            case .fileNotFound:
                return "The countries.geojson file was not found."

            case .missingProperties:
                return "A GeoJSON feature is missing country properties."
            }
        }
    }
}
