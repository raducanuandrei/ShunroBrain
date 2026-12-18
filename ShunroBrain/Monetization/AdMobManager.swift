import Foundation
import GoogleMobileAds
import UIKit

/// Production Google Mobile Ads v12 manager for Interstitial, Rewarded Video, and App Open ads.
/// Enforces conservative frequency caps to protect user retention and AdMob policy health.
@MainActor
@Observable
final class AdMobManager: NSObject, FullScreenContentDelegate {
    static let shared = AdMobManager()

    private var interstitialAd: InterstitialAd?
    private var rewardedAd: RewardedAd?
    private var appOpenAd: AppOpenAd?
    private var appOpenLoadedAt: Date?

    private(set) var isInterstitialReady: Bool = false
    private(set) var isRewardedReady: Bool = false

    private var isLoadingInterstitial = false
    private var isLoadingRewarded = false
    private var isLoadingAppOpen = false
    private var isPresentingFullScreen = false

    private var lastInterstitialShownAt: Date?
    private var lastAppOpenShownAt: Date?
    private var backgroundEnteredAt: Date?

    private var pendingDismissAction: (() -> Void)?

    // Policy & retention guardrails
    private let interstitialCooldownSeconds: TimeInterval = 75
    private let appOpenMinBackgroundSeconds: TimeInterval = 120
    private let appOpenCooldownSeconds: TimeInterval = 300
    private let appOpenMaxAgeSeconds: TimeInterval = 3.5 * 3600

    private override init() {
        super.init()
    }

    func preloadAll() {
        guard ConsentAndATTManager.shared.canRequestAds else { return }
        Task { await loadInterstitial() }
        Task { await loadRewarded() }
        Task { await loadAppOpen() }
    }

    // MARK: - Interstitial

    func loadInterstitial() async {
        guard ConsentAndATTManager.shared.canRequestAds,
              !isLoadingInterstitial,
              interstitialAd == nil else { return }
        isLoadingInterstitial = true
        defer { isLoadingInterstitial = false }

        do {
            let ad = try await InterstitialAd.load(with: AdConfig.interstitialUnitID, request: Request())
            ad.fullScreenContentDelegate = self
            interstitialAd = ad
            isInterstitialReady = true
        } catch {
            interstitialAd = nil
            isInterstitialReady = false
        }
    }

    func showInterstitialIfEligible(onComplete: @escaping () -> Void) {
        if let last = lastInterstitialShownAt,
           Date().timeIntervalSince(last) < interstitialCooldownSeconds {
            onComplete()
            return
        }

        guard !isPresentingFullScreen,
              let ad = interstitialAd,
              let presenter = ConsentAndATTManager.topViewController() else {
            Task { await loadInterstitial() }
            onComplete()
            return
        }

        isPresentingFullScreen = true
        ZenSoundEngine.shared.setAmbientMutedForAd(true)
        lastInterstitialShownAt = Date()
        interstitialAd = nil
        isInterstitialReady = false
        pendingDismissAction = { [weak self] in
            onComplete()
            Task { await self?.loadInterstitial() }
        }
        ad.present(from: presenter)
    }

    // MARK: - Rewarded Video

    func loadRewarded() async {
        guard ConsentAndATTManager.shared.canRequestAds,
              !isLoadingRewarded,
              rewardedAd == nil else { return }
        isLoadingRewarded = true
        defer { isLoadingRewarded = false }

        do {
            let ad = try await RewardedAd.load(with: AdConfig.rewardedUnitID, request: Request())
            ad.fullScreenContentDelegate = self
            rewardedAd = ad
            isRewardedReady = true
        } catch {
            rewardedAd = nil
            isRewardedReady = false
        }
    }

    /// Presents a Rewarded Video ad. If no ad is ready (e.g. offline), calls `onUnavailable` so the UI handles gracefully.
    func showRewarded(onEarned: @escaping () -> Void, onUnavailable: @escaping () -> Void) {
        guard !isPresentingFullScreen,
              let ad = rewardedAd,
              let presenter = ConsentAndATTManager.topViewController() else {
            Task { await loadRewarded() }
            onUnavailable()
            return
        }

        isPresentingFullScreen = true
        ZenSoundEngine.shared.setAmbientMutedForAd(true)
        rewardedAd = nil
        isRewardedReady = false

        var earned = false
        pendingDismissAction = { [weak self] in
            if earned {
                onEarned()
            }
            Task { await self?.loadRewarded() }
        }

        ad.present(from: presenter) {
            earned = true
        }
    }

    // MARK: - App Open Ad (on returning from background, never on initial cold launch)

    func loadAppOpen() async {
        guard ConsentAndATTManager.shared.canRequestAds,
              !isLoadingAppOpen,
              appOpenAd == nil else { return }
        isLoadingAppOpen = true
        defer { isLoadingAppOpen = false }

        do {
            let ad = try await AppOpenAd.load(with: AdConfig.appOpenUnitID, request: Request())
            ad.fullScreenContentDelegate = self
            appOpenAd = ad
            appOpenLoadedAt = Date()
        } catch {
            appOpenAd = nil
            appOpenLoadedAt = nil
        }
    }

    func noteDidEnterBackground() {
        backgroundEnteredAt = Date()
    }

    func tryShowAppOpenOnForeground() {
        guard let bgAt = backgroundEnteredAt,
              Date().timeIntervalSince(bgAt) >= appOpenMinBackgroundSeconds else {
            return
        }
        backgroundEnteredAt = nil

        if let lastShown = lastAppOpenShownAt,
           Date().timeIntervalSince(lastShown) < appOpenCooldownSeconds {
            return
        }

        if let loadedAt = appOpenLoadedAt,
           Date().timeIntervalSince(loadedAt) > appOpenMaxAgeSeconds {
            appOpenAd = nil
            appOpenLoadedAt = nil
            Task { await loadAppOpen() }
            return
        }

        guard !isPresentingFullScreen,
              let ad = appOpenAd,
              let presenter = ConsentAndATTManager.topViewController() else {
            Task { await loadAppOpen() }
            return
        }

        isPresentingFullScreen = true
        ZenSoundEngine.shared.setAmbientMutedForAd(true)
        lastAppOpenShownAt = Date()
        appOpenAd = nil
        appOpenLoadedAt = nil
        pendingDismissAction = { [weak self] in
            Task { await self?.loadAppOpen() }
        }
        ad.present(from: presenter)
    }

    // MARK: - FullScreenContentDelegate

    nonisolated func adDidDismissFullScreenContent(_ ad: any FullScreenPresentingAd) {
        Task { @MainActor in
            self.isPresentingFullScreen = false
            ZenSoundEngine.shared.setAmbientMutedForAd(false)
            let completion = self.pendingDismissAction
            self.pendingDismissAction = nil
            completion?()
        }
    }

    nonisolated func ad(_ ad: any FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: any Error) {
        Task { @MainActor in
            self.isPresentingFullScreen = false
            ZenSoundEngine.shared.setAmbientMutedForAd(false)
            let completion = self.pendingDismissAction
            self.pendingDismissAction = nil
            completion?()
        }
    }
}
