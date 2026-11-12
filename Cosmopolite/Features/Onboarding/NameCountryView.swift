import SwiftUI

struct NameCountryView: View {

    // MARK: - Dependencies
    
    @EnvironmentObject private var authSession: AuthSessionManager
    @EnvironmentObject private var toastCenter: ToastCenter
    
    // MARK: - State

    @State private var name = ""
    @State private var toastOwner = UUID()
    @State private var countries: [Country] = []

    @State private var selectedCountryCode: String? = Locale.autoupdatingCurrent.region?.identifier

    @State private var showCountrySheet = false

    // MARK: - Validation
    
    private var normalizedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    private var canContinue: Bool {
        (3...80).contains(normalizedName.count) && selectedCountry != nil && !authSession.isCompletingOnboarding
    }
    
    // MARK: - Body

    var body: some View {
        AppScreen {
            header
        } content: {
            form
        } footer: {
            footer
        }
        .task {
            loadCountries()
        }
        .sheet(isPresented: $showCountrySheet) {
            CountrySelectionSheet(
                countries: countries,
                selectedCountryCode: $selectedCountryCode
            )
        }
        .onDisappear {
            toastCenter.dismiss(for: toastOwner)
        }
    }

    // MARK: - Header

    private var header: some View {
        AppScreenHeader(
            symbol: "person.fill",
            title: "Every journey starts with a traveler.",
            subtitle: "Let yours begin with your name."
        )
    }

    // MARK: - Form

    private var form: some View {
        VStack(
            alignment: .leading,
            spacing: AppTheme.sectionSpacing
        ) {
            AppFormField("Name") {
                TextField("Enter your name", text: $name)
                    .textContentType(.name)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .appFieldStyle()
            }

            AppFormField("Country or region") {
                countryPicker
            }
        }
    }

    // MARK: - Country Picker

    private var countryPicker: some View {
        Button {
            showCountrySheet = true
        } label: {
            HStack(spacing: 10) {
                if let selectedCountry {
                    Text(selectedCountry.flag)
                }

                Text(selectedCountryName)
                    .foregroundStyle(
                        selectedCountry == nil
                            ? AppTheme.secondary
                            : AppTheme.primary
                    )

                Spacer()

                Image(systemName: "chevron.down")
                    .foregroundStyle(AppTheme.primary)
            }
            .frame(maxWidth: .infinity)
            .appFieldStyle()
            .contentShape(
                RoundedRectangle(
                    cornerRadius: AppTheme.cornerRadius
                )
            )
        }
        .buttonStyle(.plain)
        .disabled(countries.isEmpty)
        .accessibilityLabel(selectedCountryName)
    }

    // MARK: - Selected Country

    private var selectedCountry: Country? {
        guard let selectedCountryCode else {
            return nil
        }

        return countries.first {
            $0.code == selectedCountryCode
        }
    }

    private var selectedCountryName: String {
        selectedCountry?.name
            ?? String(localized: "Select country or region")
    }

    // MARK: - Footer

    private var footer: some View {
        VStack(spacing: AppTheme.sectionSpacing) {
            AppPrimaryButton("Continue", isLoading: authSession.isCompletingOnboarding, isEnabled: canContinue) {
                Task {
                    await performContinue()
                }
            }

            Button {
                // TODO: Skip action
            } label: {
                Text("Skip for now")
                    .fontWeight(.bold)
                    .underline()
                    .foregroundStyle(AppTheme.primary)
            }

            Text("You can change that anytime in Settings")
                .font(.footnote)
                .foregroundStyle(AppTheme.secondary)
                .multilineTextAlignment(.center)
        }
    }

    // MARK: - Actions
    
    @MainActor
    private func performContinue() async {
        guard canContinue,
              let countryCode = selectedCountry?.code else {
            return
        }
        
        toastCenter.dismiss(for: toastOwner)
        
        do {
            try await authSession.completeOnboarding(displayName: normalizedName, countryCode: countryCode)
        } catch let error as APIError {
            let message: String
            
            switch error {
            case .httpError(401):
                message = String(localized: "Unable to complete sign in. Please try again.")
                
            default:
                message = String(localized: "Unable to process your request right now. Please try again later.")
            }
            
            toastCenter.show(message, style: .error, owner: toastOwner, duration: nil)
        } catch is URLError {
            toastCenter.show(String(localized: "Unable to connect to the server. Check your internet connection."), style: .error, owner: toastOwner, duration: nil)
        } catch {
            toastCenter.show(String(localized: "Unable to process your request right now. Please try again later."), style: .error, owner: toastOwner, duration: nil)
        }
    }
    
    // MARK: - Data

    private func loadCountries() {
        do {
            countries = try CountriesListParser
                .loadCountries()
                .sorted {
                    $0.name.localizedCaseInsensitiveCompare(
                        $1.name
                    ) == .orderedAscending
                }
        } catch {
            print("Countries loading error: \(error)")
        }
    }
}

#Preview {
    NameCountryView()
        .environmentObject(AuthSessionManager())
        .environmentObject(ToastCenter())
}
