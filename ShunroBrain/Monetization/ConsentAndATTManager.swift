import AppTrackingTransparency
import Foundation
import GoogleMobileAds
import UIKit
import UserMessagingPlatform

/// Handles Google UMP (GDPR / UK / CH) consent and Apple ATT authorization in the Apple-approved order.
@MainActor
@Observable
final class ConsentAndATTManager {
    static let shared = ConsentAndATTManager()

    private(set) var canRequestAds: Bool = false
    private(set) var isPrivacyOptionsRequired: Bool = false
    private var hasStartedSDK: Bool = false
    private var hasBootstrapped: Bool = false

    private init() {}

    func bootstrapIfNeeded() {
        guard !hasBootstrapped else { return }
        hasBootstrapped = true

        // Allow immediate ad loading if consent was already gathered in a prior session.
        if ConsentInformation.shared.canRequestAds {
            canRequestAds = true
            startGoogleMobileAdsIfNeeded()
        }

        Task {
            await gatherConsentAndATT()
        }
    }

    private func gatherConsentAndATT() async {
        // Wait briefly so the root SwiftUI window is active before presenting UMP or ATT sheets.
        try? await Task.sleep(for: .milliseconds(600))

        let parameters = RequestParameters()
        parameters.isTaggedForUnderAgeOfConsent = false

        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            ConsentInformation.shared.requestConsentInfoUpdate(with: parameters) { _ in
                continuation.resume()
            }
        }

        if let presenter = Self.topViewController() {
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                ConsentForm.loadAndPresentIfRequired(from: presenter) { _ in
                    continuation.resume()
                }
            }
        }

        isPrivacyOptionsRequired = ConsentInformation.shared.privacyOptionsRequirementStatus == .required
        canRequestAds = ConsentInformation.shared.canRequestAds

        // Request Apple App Tracking Transparency after UMP completes so dialogs never collide.
        if ATTrackingManager.trackingAuthorizationStatus == .notDetermined {
            try? await Task.sleep(for: .milliseconds(350))
            _ = await ATTrackingManager.requestTrackingAuthorization()
        }

        if ConsentInformation.shared.canRequestAds {
            canRequestAds = true
            startGoogleMobileAdsIfNeeded()
        }
    }

    func presentPrivacyOptions() {
        guard let presenter = Self.topViewController() else { return }
        ConsentForm.presentPrivacyOptionsForm(from: presenter) { [weak self] _ in
            Task { @MainActor in
                self?.canRequestAds = ConsentInformation.shared.canRequestAds
                self?.isPrivacyOptionsRequired = ConsentInformation.shared.privacyOptionsRequirementStatus == .required
            }
        }
    }

    private func startGoogleMobileAdsIfNeeded() {
        guard !hasStartedSDK else { return }
        hasStartedSDK = true
        MobileAds.shared.start { _ in
            Task { @MainActor in
                AdMobManager.shared.preloadAll()
            }
        }
    }

    static func topViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .filter { $0.activationState == .foregroundActive }

        let root = scenes.first?.windows.first(where: { $0.isKeyWindow })?.rootViewController
            ?? scenes.first?.windows.first?.rootViewController

        var current = root
        while let presented = current?.presentedViewController {
            current = presented
        }
        return current
    }
}
