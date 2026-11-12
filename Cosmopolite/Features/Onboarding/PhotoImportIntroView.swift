import SwiftUI

struct PhotoImportIntroView: View {

    // MARK: - Actions

    let onFindPastTravels: () -> Void
    let onAddTripsManually: () -> Void

    // MARK: - Body

    var body: some View {
        AppScreen {
            header
        } content: {
            privacyCard
        } footer: {
            footer
        }
        .navigationBarBackButtonHidden(true)
    }

    // MARK: - Header

    private var header: some View {
        AppScreenHeader(
            symbol: "map.fill",
            title: "Let's create your first travel story.",
            subtitle: "Discover the places you've been through your photo locations and dates."
        )
    }

    // MARK: - Privacy Card

    private var privacyCard: some View {
        HStack(spacing: AppTheme.sectionSpacing) {

            Image(systemName: "lock")
                .font(.system(size: 40))
                .foregroundStyle(AppTheme.primary)

            VStack(alignment: .leading, spacing: 6) {

                Text("Your photos stay private")
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundStyle(AppTheme.primary)

                Text(
                    "We only use photo dates and locations to recreate your trips. Never the image content."
                )
                .font(.footnote)
                .foregroundStyle(AppTheme.secondary)
                .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(AppTheme.fieldPadding)
        .frame(maxWidth: .infinity)
        .background(
            AppTheme.border,
            in: RoundedRectangle(
                cornerRadius: AppTheme.cornerRadius
            )
        )
    }

    // MARK: - Footer

    private var footer: some View {
        VStack(spacing: AppTheme.sectionSpacing) {

            AppPrimaryButton("Find my past travels") {
                onFindPastTravels()
            }

            Button {
                onAddTripsManually()
            } label: {
                Text("Skip for now")
                    .fontWeight(.bold)
                    .underline()
                    .foregroundStyle(AppTheme.primary)
            }

            Text("You can always discover your trips later.")
                .font(.footnote)
                .foregroundStyle(AppTheme.secondary)
                .multilineTextAlignment(.center)
        }
    }
}

// MARK: - Preview

#Preview {
    PhotoImportIntroView(
        onFindPastTravels: {},
        onAddTripsManually: {}
    )
}
