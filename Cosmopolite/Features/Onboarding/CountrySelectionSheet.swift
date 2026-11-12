import SwiftUI

struct CountrySelectionSheet: View {

    // MARK: - Properties

    let countries: [Country]

    @Binding var selectedCountryCode: String?

    // MARK: - Environment

    @Environment(\.dismiss) private var dismiss

    // MARK: - State

    @State private var searchText = ""

    // MARK: - Computed Properties

    private var filteredCountries: [Country] {
        let query = searchText.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !query.isEmpty else {
            return countries
        }

        return countries.filter { country in
            country.name.localizedStandardContains(query)
                || country.code.localizedStandardContains(query)
        }
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            List(filteredCountries) { country in
                countryRow(country)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(AppTheme.background)
            .overlay {
                if filteredCountries.isEmpty {
                    emptyState
                }
            }
            .navigationTitle("Country or region")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(
                text: $searchText,
                placement: .navigationBarDrawer(
                    displayMode: .always
                ),
                prompt: "Search country or region"
            )
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
        .tint(AppTheme.primary)
        .presentationBackground(AppTheme.background)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    // MARK: - Country Row

    private func countryRow(_ country: Country) -> some View {
        Button {
            selectedCountryCode = country.code
            dismiss()
        } label: {
            HStack(spacing: 12) {
                Text(country.flag)
                    .font(.title2)
                    .frame(width: 32)
                    .accessibilityHidden(true)

                Text(country.name)
                    .font(.body)

                Spacer(minLength: 12)

                if selectedCountryCode == country.code {
                    Image(systemName: "checkmark")
                        .fontWeight(.semibold)
                        .foregroundStyle(AppTheme.primary)
                }
            }
            .foregroundStyle(AppTheme.primary)
            .padding(.vertical, 6)
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .listRowBackground(AppTheme.background)
        .listRowSeparatorTint(
            AppTheme.border.opacity(0.5)
        )
        .accessibilityAddTraits(
            selectedCountryCode == country.code
                ? .isSelected
                : []
        )
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 40))
                .foregroundStyle(AppTheme.secondary)

            Text("No countries found")
                .font(.headline)
                .foregroundStyle(AppTheme.primary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .allowsHitTesting(false)
    }
}
