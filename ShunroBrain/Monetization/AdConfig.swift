import Foundation

/// Central AdMob configuration for SHUNRO.
///
/// BEFORE APP STORE RELEASE:
/// 1. Paste your real AdMob iOS App ID into `project.yml` -> `GADApplicationIdentifier`.
/// 2. Paste your 4 production Ad Unit IDs below.
/// 3. Set `useProductionIDsInRelease = true`.
/// 4. Debug builds ALWAYS use official Google test ad units so your AdMob account is never flagged for invalid traffic.
enum AdConfig {
    /// Flip to `true` once you paste your real AdMob Unit IDs below.
    static let useProductionIDsInRelease: Bool = true

    // MARK: - Production IDs (AdMob Console -> SHUNRO iOS App)
    private static let prodBannerID       = "ca-app-pub-3667483742403629/7168574697"
    private static let prodInterstitialID = "ca-app-pub-3667483742403629/6490238647"
    private static let prodRewardedID     = "ca-app-pub-3667483742403629/5177156978"
    private static let prodAppOpenID      = "ca-app-pub-3667483742403629/3864075309"

    // MARK: - Official Google Mobile Ads iOS Test IDs
    private static let testBannerID       = "ca-app-pub-3940256099942544/2435281174"
    private static let testInterstitialID = "ca-app-pub-3940256099942544/4411468910"
    private static let testRewardedID     = "ca-app-pub-3940256099942544/1712485313"
    private static let testAppOpenID      = "ca-app-pub-3940256099942544/5575463023"

    private static var shouldUseProduction: Bool {
        #if DEBUG
        return false
        #else
        return useProductionIDsInRelease && !prodBannerID.contains("XXXX")
        #endif
    }

    static var bannerUnitID: String {
        shouldUseProduction ? prodBannerID : testBannerID
    }

    static var interstitialUnitID: String {
        shouldUseProduction ? prodInterstitialID : testInterstitialID
    }

    static var rewardedUnitID: String {
        shouldUseProduction ? prodRewardedID : testRewardedID
    }

    static var appOpenUnitID: String {
        shouldUseProduction ? prodAppOpenID : testAppOpenID
    }

    // MARK: - Legal & Support URLs (hosted free on GitHub Pages via /docs)
    static let privacyPolicyURL = URL(string: "https://raducanuandrei.github.io/ShunroBrain/privacy-policy.html")!
    static let supportURL = URL(string: "https://raducanuandrei.github.io/ShunroBrain/support.html")!
}
