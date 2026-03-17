import Foundation
import AuthenticationServices
import CryptoKit
import UIKit

enum FitbitError: LocalizedError {
    case missingConfiguration
    case invalidAuthorizationResponse
    case tokenExchangeFailed
    case noAccessToken

    var errorDescription: String? {
        switch self {
        case .missingConfiguration:
            return "Missing Fitbit configuration in Info.plist."
        case .invalidAuthorizationResponse:
            return "Fitbit authorization response was invalid."
        case .tokenExchangeFailed:
            return "Could not exchange Fitbit auth code for token."
        case .noAccessToken:
            return "No Fitbit access token found."
        }
    }
}

@MainActor
final class FitbitService {
    private let tokenStore = KeychainTokenStore()
    private let sessionProvider = AuthSessionPresentationProvider()

    func authorize() async throws {
        let config = try fitbitConfig()
        let verifier = Self.makeCodeVerifier()
        let challenge = Self.makeCodeChallenge(verifier: verifier)
        let state = UUID().uuidString

        let code = try await requestAuthCode(config: config, codeChallenge: challenge, state: state)
        let tokens = try await exchangeCodeForToken(code: code, codeVerifier: verifier, config: config)

        tokenStore.save(tokens.accessToken, for: .fitbitAccessToken)
        if let refresh = tokens.refreshToken {
            tokenStore.save(refresh, for: .fitbitRefreshToken)
        }
    }

    func disconnect() {
        tokenStore.delete(.fitbitAccessToken)
        tokenStore.delete(.fitbitRefreshToken)
    }

    func fetchTodayMetrics() async throws -> DailyMetric {
        guard let accessToken = tokenStore.read(.fitbitAccessToken) else {
            throw FitbitError.noAccessToken
        }

        async let activity = fetchJSON(
            url: URL(string: "https://api.fitbit.com/1/user/-/activities/date/today.json")!,
            token: accessToken
        )
        async let sleep = fetchJSON(
            url: URL(string: "https://api.fitbit.com/1.2/user/-/sleep/date/today.json")!,
            token: accessToken
        )
        async let heart = fetchJSON(
            url: URL(string: "https://api.fitbit.com/1/user/-/activities/heart/date/today/1d.json")!,
            token: accessToken
        )

        let activityJSON = try await activity
        let sleepJSON = try await sleep
        let heartJSON = try await heart

        let steps = (activityJSON["summary"] as? [String: Any])?["steps"] as? Int ?? 0
        let calories = (activityJSON["summary"] as? [String: Any])?["caloriesOut"] as? Double ?? 0
        let sleepMinutes = (sleepJSON["summary"] as? [String: Any])?["totalMinutesAsleep"] as? Double ?? 0

        let heartArray = heartJSON["activities-heart"] as? [[String: Any]] ?? []
        let restingHeartRate = (heartArray.first?["value"] as? [String: Any])?["restingHeartRate"] as? Double ?? 0

        return DailyMetric(
            date: Calendar.current.startOfDay(for: .now),
            source: .fitbit,
            steps: steps,
            activeCalories: calories,
            averageHeartRate: restingHeartRate,
            sleepHours: sleepMinutes / 60.0
        )
    }

    private func fitbitConfig() throws -> (clientID: String, redirectURI: String) {
        guard
            let clientID = Bundle.main.object(forInfoDictionaryKey: "FitbitClientID") as? String,
            let redirectURI = Bundle.main.object(forInfoDictionaryKey: "FitbitRedirectURI") as? String,
            !clientID.isEmpty,
            !redirectURI.isEmpty
        else {
            throw FitbitError.missingConfiguration
        }
        return (clientID, redirectURI)
    }

    private func requestAuthCode(config: (clientID: String, redirectURI: String), codeChallenge: String, state: String) async throws -> String {
        var components = URLComponents(string: "https://www.fitbit.com/oauth2/authorize")
        components?.queryItems = [
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "client_id", value: config.clientID),
            URLQueryItem(name: "redirect_uri", value: config.redirectURI),
            URLQueryItem(name: "scope", value: "activity heartrate sleep profile"),
            URLQueryItem(name: "code_challenge", value: codeChallenge),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
            URLQueryItem(name: "state", value: state)
        ]

        guard let authURL = components?.url else {
            throw FitbitError.invalidAuthorizationResponse
        }

        return try await withCheckedThrowingContinuation { continuation in
            let session = ASWebAuthenticationSession(
                url: authURL,
                callbackURLScheme: URL(string: config.redirectURI)?.scheme
            ) { callbackURL, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                guard
                    let callbackURL,
                    let callback = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false),
                    callback.queryItems?.first(where: { $0.name == "state" })?.value == state,
                    let code = callback.queryItems?.first(where: { $0.name == "code" })?.value
                else {
                    continuation.resume(throwing: FitbitError.invalidAuthorizationResponse)
                    return
                }

                continuation.resume(returning: code)
            }

            session.prefersEphemeralWebBrowserSession = true
            session.presentationContextProvider = sessionProvider
            session.start()
        }
    }

    private func exchangeCodeForToken(code: String, codeVerifier: String, config: (clientID: String, redirectURI: String)) async throws -> (accessToken: String, refreshToken: String?) {
        guard let url = URL(string: "https://api.fitbit.com/oauth2/token") else {
            throw FitbitError.tokenExchangeFailed
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        let body = [
            "client_id": config.clientID,
            "grant_type": "authorization_code",
            "redirect_uri": config.redirectURI,
            "code": code,
            "code_verifier": codeVerifier
        ]
        request.httpBody = body
            .map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? $0.value)" }
            .joined(separator: "&")
            .data(using: .utf8)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
            throw FitbitError.tokenExchangeFailed
        }

        let raw = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        guard let access = raw?["access_token"] as? String else {
            throw FitbitError.tokenExchangeFailed
        }

        let refresh = raw?["refresh_token"] as? String
        return (access, refresh)
    }

    private func fetchJSON(url: URL, token: String) async throws -> [String: Any] {
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
            throw FitbitError.tokenExchangeFailed
        }

        return (try JSONSerialization.jsonObject(with: data) as? [String: Any]) ?? [:]
    }

    private static func makeCodeVerifier() -> String {
        let raw = UUID().uuidString + UUID().uuidString
        return raw.replacingOccurrences(of: "-", with: "")
    }

    private static func makeCodeChallenge(verifier: String) -> String {
        let digest = SHA256.hash(data: Data(verifier.utf8))
        let base64 = Data(digest).base64EncodedString()
        return base64
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}

private final class AuthSessionPresentationProvider: NSObject, ASWebAuthenticationPresentationContextProviding {
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first(where: \.isKeyWindow) ?? ASPresentationAnchor()
    }
}
