import SwiftUI

enum MapMode: String, CaseIterable, Identifiable {

    case been
    case plan
    case wish

    var id: String {
        rawValue
    }

    var title: LocalizedStringKey {

        switch self {

        case .been:
            "Been"

        case .plan:
            "Plan"

        case .wish:
            "Wish"
        }
    }

    var icon: String {

        switch self {

        case .been:
            "checkmark.circle"

        case .plan:
            "calendar"

        case .wish:
            "heart"
        }
    }
}
