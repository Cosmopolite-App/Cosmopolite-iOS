import SwiftUI

struct AppFormField<Content: View>: View {

    let title: LocalizedStringKey
    private let content: Content

    init(
        _ title: LocalizedStringKey,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.title3)
                .fontWeight(.bold)
                .foregroundStyle(AppTheme.primary)

            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
