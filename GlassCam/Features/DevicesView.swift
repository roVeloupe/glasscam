import SwiftUI

struct DevicesView: View {
    @Environment(AppModel.self) private var model
    @State private var reloadToken = UUID()

    var body: some View {
        ZStack {
            AuroraBackground()

            if model.isLoggedIn {
                JiaWebView(url: URL(string: "https://my.jia.360.cn/web/myList")!,
                           scanSNs: true,
                           onCookies: { model.ingest(cookies: $0) },
                           onSNs: { model.addSNs($0) })
                .id(reloadToken)
                .ignoresSafeArea(edges: .bottom)

                VStack(spacing: 0) {
                    HStack(spacing: 10) {
                        HStack(spacing: 7) {
                            Circle()
                                .fill(Color.green)
                                .frame(width: 7, height: 7)
                            Text("设备")
                                .font(.subheadline.weight(.semibold))
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .glassEffect(.regular, in: Capsule())

                        Spacer()

                        Button {
                            reloadToken = UUID()
                        } label: {
                            Image(systemName: "arrow.clockwise")
                                .font(.subheadline.weight(.semibold))
                                .frame(width: 38, height: 38)
                        }
                        .glassEffect(.regular, in: Circle())
                        .accessibilityLabel("刷新")
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 6)

                    Spacer()

                    Text("点开设备即可查看实时画面 · 序列号会自动收录")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .glassEffect(.regular, in: Capsule())
                        .padding(.bottom, 10)
                }
            } else {
                LoginView()
            }
        }
    }
}