import Foundation

struct Country: Decodable, Identifiable, Hashable {
    let code: String
    let name: String

    var id: String { code }

    var flag: String {
        if code.uppercased() == "IL" {
            return "🌍"
        }
        
        let scalars = code.uppercased().unicodeScalars

        guard scalars.count == 2,
              scalars.allSatisfy({ (65...90).contains($0.value) })
        else {
            return "🌍"
        }

        return String(
            String.UnicodeScalarView(
                scalars.compactMap {
                    UnicodeScalar($0.value + 127397)
                }
            )
        )
    }
}
