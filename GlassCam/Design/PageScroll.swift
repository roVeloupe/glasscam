import SwiftUI
import UIKit

/// A vertical ScrollView whose content is pinned to the screen width.
/// Avoids intrinsic-width children (long captions, text fields) pushing
/// glass cards wider than the viewport.
struct PageScroll<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                content
                    .frame(width: max(min(proxy.size.width, UIScreen.main.bounds.width) - 36, 1))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .scrollIndicators(.hidden)
        }
    }
}