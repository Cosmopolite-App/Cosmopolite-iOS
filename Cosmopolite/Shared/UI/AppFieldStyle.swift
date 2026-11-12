import SwiftUI

struct AppFieldStyle: ViewModifier {

    var isError: Bool = false

    func body(content: Content) -> some View {
        content
            .font(.body)
            .foregroundStyle(AppTheme.primary)
            .padding(AppTheme.fieldPadding)
            .background(
                Color.white,
                in: RoundedRectangle(
                    cornerRadius: AppTheme.cornerRadius
                )
            )
            .overlay {
                RoundedRectangle(
                    cornerRadius: AppTheme.cornerRadius
                )
                .stroke(
                    isError ? Color.red : AppTheme.border,
                    lineWidth: 2
                )
            }
    }
}

extension View {
    func appFieldStyle(isError: Bool = false) -> some View {
        modifier(AppFieldStyle(isError: isError))
    }
}
