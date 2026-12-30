import Foundation

enum APIConfiguration {

    static let environment: String = {
        requiredValue(for: "API_ENVIRONMENT")
    }()

    static let baseURL: URL = {
        let scheme = requiredValue(for: "API_SCHEME")
        let host = requiredValue(for: "API_HOST")

        guard scheme == "https",
              let url = URL(string: "\(scheme)://\(host)"),
              url.host != nil else {
            fatalError("Invalid API configuration.")
        }

        return url
    }()

    private static func requiredValue(
        for key: String
    ) -> String {
        guard let value = Bundle.main.object(
            forInfoDictionaryKey: key
        ) as? String,
              !value.isEmpty,
              !value.contains("$(") else {
            fatalError("Missing API configuration: \(key)")
        }

        return value
    }
}
