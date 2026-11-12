import SwiftUI

struct AppScreen<Header: View, Content: View, Footer: View>: View {

    private let header: Header
    private let content: Content
    private let footer: Footer

    init(
        @ViewBuilder header: () -> Header,
        @ViewBuilder content: () -> Content,
        @ViewBuilder footer: () -> Footer
    ) {
        self.header = header()
        self.content = content()
        self.footer = footer()
    }

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: 0) {
                    header

                    Spacer(minLength: 48)

                    content

                    Spacer(minLength: 48)

                    footer
                }
                .frame(maxWidth: 480)
                .frame(
                    minHeight: max(
                        0,
                        geometry.size.height
                            - AppTheme.horizontalPadding * 2
                    )
                )
                .padding(AppTheme.horizontalPadding)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
        }
        .background(AppTheme.background.ignoresSafeArea())
    }
}
