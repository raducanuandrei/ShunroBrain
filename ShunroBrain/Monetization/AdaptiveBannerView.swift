import GoogleMobileAds
import SwiftUI
import UIKit

/// Cleanly isolated Adaptive Banner container for Home, Stats, Practice, and Results screens.
/// Never placed on active timed gameplay screens to prevent accidental clicks.
struct AdaptiveBannerContainer: View {
    @Environment(LanguageManager.self) private var languageManager
    @State private var adHeight: CGFloat = 54
    @State private var isLoaded: Bool = false

    var body: some View {
        VStack(spacing: 0) {
            Divider()
                .overlay(ShunroColor.hairline)

            GeometryReader { geo in
                let width = max(geo.size.width - 24, 320)
                ZStack {
                    RoundedRectangle(cornerRadius: ShunroRadius.sm, style: .continuous)
                        .fill(ShunroColor.surfaceSubtle)
                        .overlay(
                            RoundedRectangle(cornerRadius: ShunroRadius.sm, style: .continuous)
                                .stroke(ShunroColor.hairline, lineWidth: 1)
                        )
                        .overlay(
                            Text(L10n.t(.sponsoredAd, languageManager.current))
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundStyle(ShunroColor.subtleText)
                                .opacity(isLoaded ? 0 : 1)
                        )

                    if ConsentAndATTManager.shared.canRequestAds {
                        AdMobBannerRepresentable(
                            adUnitID: AdConfig.bannerUnitID,
                            width: width,
                            adHeight: $adHeight,
                            isLoaded: $isLoaded
                        )
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
            }
            .frame(height: max(adHeight, 50) + 12)
        }
        .background(ShunroColor.washi)
    }
}

private struct AdMobBannerRepresentable: UIViewRepresentable {
    let adUnitID: String
    let width: CGFloat
    @Binding var adHeight: CGFloat
    @Binding var isLoaded: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> BannerView {
        let banner = BannerView()
        banner.adUnitID = adUnitID
        banner.delegate = context.coordinator
        banner.rootViewController = ConsentAndATTManager.topViewController()

        let adaptiveSize = currentOrientationAnchoredAdaptiveBanner(width: width)
        banner.adSize = adaptiveSize
        context.coordinator.lastLoadedWidth = width
        DispatchQueue.main.async {
            self.adHeight = adaptiveSize.size.height
        }
        banner.load(Request())
        return banner
    }

    func updateUIView(_ uiView: BannerView, context: Context) {
        if uiView.rootViewController == nil {
            uiView.rootViewController = ConsentAndATTManager.topViewController()
        }
        if abs(context.coordinator.lastLoadedWidth - width) > 24 {
            context.coordinator.lastLoadedWidth = width
            let adaptiveSize = currentOrientationAnchoredAdaptiveBanner(width: width)
            uiView.adSize = adaptiveSize
            DispatchQueue.main.async {
                self.adHeight = adaptiveSize.size.height
            }
            uiView.load(Request())
        }
    }

    final class Coordinator: NSObject, BannerViewDelegate {
        let parent: AdMobBannerRepresentable
        var lastLoadedWidth: CGFloat = 0

        init(parent: AdMobBannerRepresentable) {
            self.parent = parent
        }

        func bannerViewDidReceiveAd(_ bannerView: BannerView) {
            DispatchQueue.main.async {
                self.parent.isLoaded = true
                self.parent.adHeight = bannerView.adSize.size.height
            }
        }

        func bannerView(_ bannerView: BannerView, didFailToReceiveAdWithError error: any Error) {
            DispatchQueue.main.async {
                self.parent.isLoaded = false
            }
        }
    }
}
