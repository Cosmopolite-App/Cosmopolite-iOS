import SwiftUI

struct LoginView: View {

    // MARK: - Dependencies

    @EnvironmentObject private var authSession: AuthSessionManager
    @EnvironmentObject private var toastCenter: ToastCenter
    @EnvironmentObject private var authNavigation: AuthNavigationCoordinator

    // MARK: - State

    @State private var toastOwner = UUID()

    @State private var email = ""
    @State private var password = ""
    @State private var isPasswordVisible = false

    // MARK: - Validation

    private var isEmailValid: Bool {
        EmailValidator.isValid(for: email)
    }

    private var canLogIn: Bool {
        isEmailValid
            && !password.isEmpty
            && !authSession.isLoggingIn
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
        .onAppear {
            if let verifiedEmail =
                authNavigation.completedVerification?.email {
                email = verifiedEmail
            }
        }
        .onDisappear {
            toastCenter.dismiss(for: toastOwner)
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(spacing: 8) {
            Text("cosmopolite.")
                .font(
                    .system(
                        size: 48,
                        weight: .bold,
                        design: .rounded
                    )
                )
                .foregroundStyle(AppTheme.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Text("Make the world your story.")
                .font(.title3)
                .foregroundStyle(AppTheme.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Form

    private var form: some View {
        VStack(
            alignment: .leading,
            spacing: AppTheme.sectionSpacing
        ) {
            emailField

            passwordField
        }
    }

    // MARK: - Email Field

    private var emailField: some View {
        AppFormField("Email") {
            TextField(
                "",
                text: $email,
                prompt: Text("Enter your email")
                    .foregroundStyle(AppTheme.secondary)
            )
            .textContentType(.emailAddress)
            .keyboardType(.emailAddress)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .appFieldStyle(
                isError: !email.isEmpty && !isEmailValid
            )

            if !email.isEmpty && !isEmailValid {
                Label(
                    "Please enter a valid email address",
                    systemImage: "exclamationmark.circle"
                )
                .font(.footnote)
                .foregroundStyle(.red)
            }
        }
    }

    // MARK: - Password Field

    private var passwordField: some View {
        AppFormField("Password") {
            HStack(spacing: 8) {
                Group {
                    if isPasswordVisible {
                        TextField(
                            "",
                            text: $password,
                            prompt: Text("Enter your password")
                                .foregroundStyle(AppTheme.secondary)
                        )
                    } else {
                        SecureField(
                            "",
                            text: $password,
                            prompt: Text("Enter your password")
                                .foregroundStyle(AppTheme.secondary)
                        )
                    }
                }
                .textContentType(.password)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()

                Button {
                    isPasswordVisible.toggle()
                } label: {
                    Image(
                        systemName: isPasswordVisible
                            ? "eye.slash"
                            : "eye"
                    )
                    .foregroundStyle(AppTheme.secondary)
                    .frame(width: 32, height: 32)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(
                    isPasswordVisible
                        ? "Hide password"
                        : "Show password"
                )
            }
            .appFieldStyle()

            Button {
                // TODO: Password recovery
            } label: {
                Text("Forgot password?")
                    .font(.body)
                    .foregroundStyle(AppTheme.secondary)
                    .underline()
                    .frame(
                        maxWidth: .infinity,
                        alignment: .trailing
                    )
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Footer

    private var footer: some View {
        VStack(spacing: AppTheme.sectionSpacing) {
            AppPrimaryButton(
                "Log in",
                isLoading: authSession.isLoggingIn,
                isEnabled: canLogIn
            ) {
                Task {
                    await performLogin()
                }
            }

            HStack(spacing: 4) {
                Text("New to cosmopolite?")
                    .foregroundStyle(AppTheme.secondary)

                NavigationLink {
                    RegisterView()
                } label: {
                    Text("Register")
                        .fontWeight(.bold)
                        .underline()
                        .foregroundStyle(AppTheme.primary)
                }
            }
            .font(.body)
        }
    }

    // MARK: - Actions

    @MainActor
    private func performLogin() async {
        guard canLogIn else {
            return
        }

        toastCenter.dismiss(for: toastOwner)

        do {
            try await authSession.login(
                email: email,
                password: password
            )

            password = ""
            isPasswordVisible = false

            authNavigation.clearCompletedVerification()

            toastCenter.show(
                String(localized: "Signed in successfully."),
                style: .success,
                duration: .seconds(4)
            )

        } catch let error as APIError {
            switch error {
            case .httpError(401):
                toastCenter.show(
                    String(
                        localized: "Unable to sign in. Check your credentials or confirm your email."
                    ),
                    style: .error,
                    owner: toastOwner,
                    duration: nil
                )

            case .httpError(429):
                toastCenter.show(
                    String(
                        localized: "Too many login attempts. Please try again later."
                    ),
                    style: .warning,
                    owner: toastOwner,
                    duration: nil
                )

            default:
                toastCenter.show(
                    String(
                        localized: "Unable to complete sign in. Please try again."
                    ),
                    style: .error,
                    owner: toastOwner,
                    duration: nil
                )
            }

        } catch is URLError {
            toastCenter.show(
                String(
                    localized: "Unable to connect to the server. Check your internet connection."
                ),
                style: .error,
                owner: toastOwner,
                duration: nil
            )

        } catch {
            toastCenter.show(
                String(
                    localized: "Unable to complete sign in. Please try again."
                ),
                style: .error,
                owner: toastOwner,
                duration: nil
            )
        }
    }
}

// MARK: - Preview

#Preview {
    LoginView()
        .environmentObject(AuthSessionManager())
        .environmentObject(ToastCenter())
        .environmentObject(AuthNavigationCoordinator())
}
