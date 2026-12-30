import SwiftUI

struct HomeView: View {

    // MARK: - Environment

    @EnvironmentObject private var authSession: AuthSessionManager

    // MARK: - Map State

    @AppStorage("mapMode")
    private var mapMode: MapMode = .been
    
    // MARK: - Temporary Map Data

    private var highlightedCountryCodes: Set<String> {

        switch mapMode {

        case .been:
            return ["PL", "DE", "IT", "CZ"]

        case .plan:
            return ["FR", "ES"]

        case .wish:
            return ["NO", "SE", "GB"]
        }
    }

    // MARK: - State

    @State private var showLogoutConfirmation = false
    @State private var showLogoutError = false

    // MARK: - Body

    var body: some View {

        ZStack(alignment: .top) {

            CountriesMapView(
                highlightedCountryCodes: highlightedCountryCodes
            )
            .ignoresSafeArea()

            topControls
                .padding(.horizontal, 20)
                .padding(.top, 12)
        }
        .confirmationDialog(
            "Log out?",
            isPresented: $showLogoutConfirmation,
            titleVisibility: .visible
        ) {

            Button("Log out", role: .destructive) {

                Task {
                    await performLogout()
                }
            }

            Button("Cancel", role: .cancel) {}

        } message: {

            Text(
                "You will need to sign in again to access your account."
            )
        }
        .alert(
            "Unable to log out",
            isPresented: $showLogoutError
        ) {

            Button("OK", role: .cancel) {}

        } message: {

            Text("Please try again.")
        }
    }

    // MARK: - Top Controls

    private var topControls: some View {

        HStack(spacing: 12) {

            MapModePicker(selection: $mapMode)
                .frame(maxWidth: 320)

            Spacer(minLength: 0)

            logoutButton
        }
    }

    // MARK: - Logout Button

    private var logoutButton: some View {

        Button {

            showLogoutConfirmation = true

        } label: {

            Image(
                systemName: "rectangle.portrait.and.arrow.right"
            )
            .font(.system(
                size: 18,
                weight: .semibold
            ))
            .foregroundStyle(AppTheme.primary)
            .frame(width: 44, height: 44)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .accessibilityLabel("Log out")
        .disabled(authSession.isLoggingOut)
    }

    // MARK: - Logout Action

    @MainActor
    private func performLogout() async {

        do {

            try await authSession.logout()

        } catch {

            if authSession.sessionState != .unauthenticated {

                showLogoutError = true
            }
        }
    }
}

// MARK: - Preview

#Preview {

    HomeView()
        .environmentObject(AuthSessionManager())
}
