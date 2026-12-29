import Foundation
import UIKit

enum APIError: LocalizedError {
    case insecureResponse
    case invalidResponse
    case httpError(Int)
    
    var errorDescription: String? {
        switch self {
        case .insecureResponse:
            return "The server responded with an invalid certificate."
        case .invalidResponse:
            return "The server responded with an invalid response."
        case .httpError(let code):
            return "The server responded with an error: \(code)"
        }
    }
}

enum EmailConfirmationFailure: Error {
    case invalidCode
    case invalidSession
    case rateLimited(retryAfterSeconds: Int?)
}

private struct EmailConfirmationErrorResponse: Decodable {
    let message: String?
    let retryAfterSeconds: Int?
}

final class APIClient {
    static let shared = APIClient()
    
    private let baseURL = URL(string: "https://localhost:7061")!
    
    private let session = URLSession.shared
    
    private init() {}
    
    func checkConnection() async throws -> Int {
        guard baseURL.scheme == "https" else {
            throw APIError.insecureResponse
        }
        
        let url = baseURL.appending(path: "openapi/v1.json")
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        
        let (_, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }
        
        guard (200...299).contains(httpResponse.statusCode) else {
            throw APIError.httpError(httpResponse.statusCode)
        }
        
        return httpResponse.statusCode
    }
    
    func register(_ registration: RegisterRequest) async throws -> RegistrationAcceptedResponse {
        
        let url = baseURL.appending(path: "api/auth/register")
        
        var request = URLRequest(url: url)
        
        request.httpMethod = "POST"
        request.timeoutInterval = 20
        
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        
        request.setValue(Locale.preferredLanguages.first ?? "en", forHTTPHeaderField: "Accept-Language")
        
        request.httpBody = try JSONEncoder().encode(registration)
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }
        
        guard httpResponse.statusCode == 202 else {
            throw APIError.httpError(httpResponse.statusCode)
        }
        
        return try JSONDecoder().decode(RegistrationAcceptedResponse.self, from: data)
    }

    
    func resumeVerification(
        email: String,
        password: String
    ) async throws -> ResumeVerificationResponse {
        
        let url = baseURL.appending(path: "api/auth/resume-verification")
        
        var request = URLRequest(url: url)
        
        request.httpMethod = "POST"
        request.timeoutInterval = 20
        
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        
        let normalizedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        
        let body = ResumeVerificationRequest(email: normalizedEmail, password: password)
        
        request.httpBody = try JSONEncoder().encode(body)
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }
        
        guard httpResponse.statusCode == 200 else {
            throw APIError.httpError(httpResponse.statusCode)
        }
        
        return try JSONDecoder().decode(ResumeVerificationResponse.self, from: data)
    }
    
    func confirmEmail(verificationToken: String, code: String) async throws {
        let url = baseURL.appending(path: "api/auth/confirm-email")
        
        var request = URLRequest(url: url)
        
        request.httpMethod = "POST"
        request.timeoutInterval = 20
        
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        
        let body = [
            "verificationToken": verificationToken,
            "code": code
        ]
        
        request.httpBody = try JSONEncoder().encode(body)
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }
        
        let errorResponse = try? JSONDecoder().decode(EmailConfirmationErrorResponse.self, from: data)
        
        switch httpResponse.statusCode {
        case 200: return
        case 400:
            switch errorResponse?.message  {
            case "Invalid or expired code.": throw EmailConfirmationFailure.invalidCode
                
            case "Invalid or expired verification session.":
                throw EmailConfirmationFailure.invalidSession
                
            default:
                throw APIError.httpError(400)
            }
            
        case 429:
            let retryAfterHeader = httpResponse.value(forHTTPHeaderField: "Retry-After")
            
            let retryAfterSeconds = retryAfterHeader.flatMap { Int($0) } ?? errorResponse?.retryAfterSeconds
            
            throw EmailConfirmationFailure.rateLimited(retryAfterSeconds: retryAfterSeconds)
            
        default: throw APIError.httpError(httpResponse.statusCode)
        }
    }
    
    func resendConfirmation(verificationToken: String) async throws {
        let url = baseURL.appending(path: "api/auth/resend-confirmation")
        
        var request = URLRequest(url: url)
        
        request.httpMethod = "POST"
        request.timeoutInterval = 20
        
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        
        request.setValue(Locale.preferredLanguages.first ?? "en", forHTTPHeaderField: "Accept-Language")
        
        let body = [
            "verificationToken": verificationToken
        ]
        
        request.httpBody = try JSONEncoder().encode(body)
        
        let (_, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }
        
        guard httpResponse.statusCode == 200 else {
            throw APIError.httpError(httpResponse.statusCode)
        }
    }
    
    @MainActor
    func login(
        email: String,
        password: String
    ) async throws -> AuthTokensResponse {
        
        guard baseURL.scheme == "https" else {
            throw APIError.insecureResponse
        }
        
        let url = baseURL.appending(path: "api/auth/login")
        
        var request = URLRequest(url: url)
        
        request.httpMethod = "POST"
        request.timeoutInterval = 20
        
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let normalizedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        
        let device = UIDevice.current
        
        let loginRequest = LoginRequest(email: normalizedEmail, password: password, deviceName: device.model, platform: "iOS", operatingSystem: "\(device.systemName) \(device.systemVersion)", appVersion: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String)
        
        request.httpBody = try JSONEncoder().encode(loginRequest)
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }
        
        guard httpResponse.statusCode == 200 else {
            throw APIError.httpError(httpResponse.statusCode)
        }
        
        let tokens = try JSONDecoder().decode(AuthTokensResponse.self, from: data)
        
        guard tokens.tokenType.caseInsensitiveCompare("Bearer") == .orderedSame, !tokens.accessToken.isEmpty, !tokens.refreshToken.isEmpty, tokens.expiresIn > 0 else {
            throw APIError.invalidResponse
        }
        
        return tokens
    }
    
    func refreshSession(refreshToken: String) async throws -> AuthTokensResponse {
        guard baseURL.scheme == "https" else { throw APIError.insecureResponse }
        
        guard !refreshToken.isEmpty else { throw APIError.invalidResponse }
        
        let url = baseURL.appending(path: "api/auth/refresh")
        
        var request = URLRequest(url: url)
        
        request.httpMethod = "POST"
        request.timeoutInterval = 20
        request.cachePolicy = .reloadIgnoringLocalCacheData
        
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        request.setValue("no-store", forHTTPHeaderField: "Cache-Control")
        
        let body = RefreshSessionRequest(refreshToken: refreshToken)
        
        request.httpBody = try JSONEncoder().encode(body)
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }
        
        guard httpResponse.statusCode == 200 else {
            throw APIError.httpError(httpResponse.statusCode)
        }
        
        let tokens = try JSONDecoder().decode(AuthTokensResponse.self, from: data)
        
        guard tokens.tokenType.caseInsensitiveCompare("Bearer") == .orderedSame, !tokens.accessToken.isEmpty, !tokens.refreshToken.isEmpty, tokens.expiresIn > 0 else {
            throw APIError.invalidResponse
        }
        
        return tokens
    }
    
    
    func logout(refreshToken: String) async throws {

        guard baseURL.scheme == "https" else {
            throw APIError.insecureResponse
        }

        guard !refreshToken.isEmpty else {
            throw APIError.invalidResponse
        }

        let url = baseURL.appending(path: "api/auth/logout")

        var request = URLRequest(url: url)

        request.httpMethod = "POST"
        request.timeoutInterval = 20
        request.cachePolicy = .reloadIgnoringLocalCacheData

        request.setValue(
            "application/json",
            forHTTPHeaderField: "Accept"
        )

        request.setValue(
            "application/json",
            forHTTPHeaderField: "Content-Type"
        )

        request.setValue(
            "no-store",
            forHTTPHeaderField: "Cache-Control"
        )

        let body = RefreshSessionRequest(
            refreshToken: refreshToken
        )

        request.httpBody = try JSONEncoder().encode(body)

        let (_, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        guard httpResponse.statusCode == 204 else {
            throw APIError.httpError(httpResponse.statusCode)
        }
    }

    
    
    func getCurrentUser(
        accessToken: String
    ) async throws -> CurrentUserResponse {
        guard baseURL.scheme == "https" else {
            throw APIError.insecureResponse
        }
        
        guard !accessToken.isEmpty else {
            throw APIError.invalidResponse
        }
        
        let url = baseURL.appending(path: "api/auth/me")
        
        var request = URLRequest(url: url)
        
        request.httpMethod = "GET"
        request.timeoutInterval = 20
        request.cachePolicy = .reloadIgnoringLocalCacheData
        
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        
        request.setValue("no-store", forHTTPHeaderField: "Cache-Control")
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }
        
        guard httpResponse.statusCode == 200 else {
            throw APIError.httpError(httpResponse.statusCode)
        }
        
        let user = try JSONDecoder().decode(CurrentUserResponse.self, from: data)
        
        return user
    }
    
    
    func completeOnboarding(
        displayName: String,
        countryOfOriginCode: String,
        accessToken: String
    ) async throws {

        guard baseURL.scheme == "https" else {
            throw APIError.insecureResponse
        }

        guard !accessToken.isEmpty else {
            throw APIError.invalidResponse
        }

        let url = baseURL.appending(
            path: "api/account/onboarding"
        )

        var request = URLRequest(url: url)

        request.httpMethod = "PUT"
        request.timeoutInterval = 20
        request.cachePolicy = .reloadIgnoringLocalCacheData

        request.setValue(
            "application/json",
            forHTTPHeaderField: "Content-Type"
        )

        request.setValue(
            "application/json",
            forHTTPHeaderField: "Accept"
        )

        request.setValue(
            "Bearer \(accessToken)",
            forHTTPHeaderField: "Authorization"
        )

        request.setValue(
            "no-store",
            forHTTPHeaderField: "Cache-Control"
        )

        let body = [
            "displayName": displayName,
            "countryOfOriginCode": countryOfOriginCode
        ]

        request.httpBody = try JSONEncoder().encode(body)

        let (_, response) = try await session.data(
            for: request
        )

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            throw APIError.httpError(httpResponse.statusCode)
        }
    }
}
