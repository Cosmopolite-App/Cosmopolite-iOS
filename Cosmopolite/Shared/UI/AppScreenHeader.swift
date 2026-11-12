import SwiftUI

struct AppScreenHeader: View {

    var symbol: String? = nil
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey

    var body: some View {
        VStack(spacing: 8) {
            if let symbol {
                Image(systemName: symbol)
                    .font(.system(size: 60))
                    .foregroundStyle(.white)
                    .frame(width: 112, height: 112)
                    .background(
                        AppTheme.primary,
                        in: RoundedRectangle(
                            cornerRadius: AppTheme.cornerRadius
                        )
                    )
            }

            Text(title)
                .font(.title)
                .fontWeight(.bold)
                .foregroundStyle(AppTheme.primary)
                .multilineTextAlignment(.center)

            Text(subtitle)
                .font(.title3)
                .foregroundStyle(AppTheme.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }
}

