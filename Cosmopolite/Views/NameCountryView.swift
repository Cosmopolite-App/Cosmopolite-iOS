//
//  NameCountryView.swift
//  Cosmopolite
//
//  Created by Jakub Gardynik on 03/11/2026.
//

import SwiftUI

struct NameCountryView: View {

    @State private var name = ""

    @Environment(\.locale) private var locale

    @State private var selectedCountryCode: String?
    @State private var countrySearch = ""
    @State private var showCountries = false

    @FocusState private var countryFocused: Bool

    private struct Country: Identifiable {
        let id: String
        let name: String
    }

    private var countries: [Country] {
        Locale.Region.isoRegions.compactMap { region in

            guard let name = locale.localizedString(
                forRegionCode: region.identifier
            ) else {
                return nil
            }

            return Country(
                id: region.identifier,
                name: name
            )

        }
        .sorted {
            $0.name.compare(
                $1.name,
                options: .caseInsensitive,
                locale: locale
            ) == .orderedAscending
        }
    }

    private var filteredCountries: [Country] {

        if countrySearch.isEmpty {
            return countries
        }

        return countries.filter {
            $0.name.range(
                of: countrySearch,
                options: [
                    .caseInsensitive,
                    .diacriticInsensitive
                ],
                locale: locale
            ) != nil
        }
    }

    private var countryText: Binding<String> {
        Binding(
            get: {

                if let code = selectedCountryCode {
                    return locale.localizedString(
                        forRegionCode: code
                    ) ?? code
                }

                return countrySearch
            },

            set: { value in
                countrySearch = value
                selectedCountryCode = nil
                showCountries = true
            }
        )
    }

    var body: some View {

        ZStack {

            Color("MainBackground")
                .ignoresSafeArea()

            GeometryReader { geometry in

                ScrollView {

                    VStack {
                        VStack(spacing: 8) {

                            Image(systemName: "person.fill")
                                .font(.system(size: 60))
                                .foregroundStyle(Color.white)
                                .frame(width: 112, height: 112)
                                .background(
                                    RoundedRectangle(cornerRadius: 14)
                                        .fill(Color("MainColor"))
                                )

                            Text("Every journey starts with a traveler.")
                                .font(.title)
                                .foregroundStyle(Color("MainColor"))
                                .fontWeight(.bold)
                                .multilineTextAlignment(.center)
                                .fixedSize(
                                    horizontal: false,
                                    vertical: true
                                )
                                .layoutPriority(1)

                            Text("Let yours begin with your name.")
                                .font(.title3)
                                .foregroundStyle(Color("MainColorLight"))
                                .multilineTextAlignment(.center)
                                .fixedSize(
                                    horizontal: false,
                                    vertical: true
                                )
                        }

                        VStack(spacing: 12) {

                            Spacer()

                            Text("Name")
                                .font(.title3)
                                .fontWeight(.bold)
                                .foregroundStyle(Color("MainColor"))
                                .frame(
                                    maxWidth: .infinity,
                                    alignment: .leading
                                )

                            TextField(
                                "",
                                text: $name,
                                prompt: Text("Enter your name")
                                    .foregroundStyle(
                                        Color("AdditionalColor")
                                    )
                            )
                            .textContentType(.name)
                            .keyboardType(.default)
                            .textInputAutocapitalization(.words)
                            .autocorrectionDisabled()
                            .font(.body)
                            .foregroundStyle(Color("MainColor"))
                            .padding(16)
                            .background(
                                RoundedRectangle(cornerRadius: 14)
                                    .fill(Color.white)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(
                                        Color("AdditionalColor"),
                                        lineWidth: 2
                                    )
                            )

                            VStack(spacing: 4) {

                                Text("Country")
                                    .font(.title3)
                                    .fontWeight(.bold)
                                    .foregroundStyle(Color("MainColor"))
                                    .frame(
                                        maxWidth: .infinity,
                                        alignment: .leading
                                    )

                                HStack {

                                    TextField(
                                        "Select country",
                                        text: countryText
                                    )
                                    .focused($countryFocused)
                                    .textInputAutocapitalization(.words)
                                    .onTapGesture {
                                        showCountries = true
                                    }

                                    Button {
                                        showCountries.toggle()
                                    } label: {

                                        Image(
                                            systemName: showCountries
                                                ? "chevron.up"
                                                : "chevron.down"
                                        )
                                        .foregroundStyle(
                                            Color("MainColor")
                                        )
                                    }
                                }
                                .font(.body)
                                .foregroundStyle(Color("MainColor"))
                                .padding(16)
                                .background(
                                    RoundedRectangle(cornerRadius: 14)
                                        .fill(Color.white)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14)
                                        .stroke(
                                            Color("AdditionalColor"),
                                            lineWidth: 2
                                        )
                                )
                                .overlay(alignment: .topLeading) {

                                    if showCountries {

                                        ScrollView {

                                            LazyVStack(
                                                alignment: .leading,
                                                spacing: 0
                                            ) {

                                                ForEach(filteredCountries) { item in

                                                    Button {

                                                        selectedCountryCode = item.id
                                                        countrySearch = ""
                                                        showCountries = false
                                                        countryFocused = false

                                                    } label: {

                                                        Text(item.name)
                                                            .foregroundStyle(
                                                                Color("MainColor")
                                                            )
                                                            .frame(
                                                                maxWidth: .infinity,
                                                                alignment: .leading
                                                            )
                                                            .padding(12)
                                                    }

                                                    Divider()
                                                }
                                            }
                                        }
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 120)
                                        .background(Color.white)
                                        .clipShape(
                                            RoundedRectangle(cornerRadius: 14)
                                        )
                                        .offset(y: 60)
                                    }
                                }
                            }
                        }
                        .zIndex(1)

                        VStack(spacing: 12) {

                            Spacer()

                            Button {

                            } label: {

                                Text("Continue")
                                    .frame(maxWidth: .infinity)
                                    .font(.body)
                                    .fontWeight(.bold)
                                    .foregroundStyle(Color.white)
                                    .padding(16)
                                    .background(
                                        RoundedRectangle(cornerRadius: 14)
                                            .fill(Color("MainColor"))
                                    )
                            }

                            HStack {

                                Button {

                                } label: {

                                    Text("Skip for now")
                                        .fontWeight(.bold)
                                        .underline(true)
                                        .foregroundStyle(Color("MainColor"))
                                }
                            }
                            .font(.body)

                            VStack(spacing: 8) {

                                Text("You can change that anytime in Settings")
                                    .font(.footnote)
                                    .foregroundStyle(
                                        Color("MainColorLight")
                                    )
                                    .multilineTextAlignment(.center)
                                    .fixedSize(
                                        horizontal: false,
                                        vertical: true
                                    )
                                    .frame(maxWidth: .infinity)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .frame(
                        minHeight: max(
                            0,
                            geometry.size.height - 48
                        ),
                        alignment: .top
                    )
                    .padding(24)
                }
                .scrollIndicators(.hidden)
                .scrollDismissesKeyboard(.interactively)
            }
        }
    }
}

#Preview {
    NameCountryView()
}
