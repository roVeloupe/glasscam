import SwiftUI

struct LoginView: View {
    @Environment(AppModel.self) private var model
    @State private var showLogin = false

    var body: some View {
        ZStack {
            AuroraBackground()

            PageScroll {
                VStack(spacing: 26) {
                    Spacer(minLength: 48)

                    Image(systemName: "video.badge.waveform.fill")
                        .font(.system(size: 46, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 112, height: 112)
                        .glassEffect(.regular, in: Circle())

                    VStack(spacing: 8) {
                        Text("GlassCam")
                            .font(.system(size: 40, weight: .bold, design: .rounded))
                        Text("360 智能摄像机 · 液态玻璃客户端")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    VStack(alignment: .leading, spacing: 18) {
                        FeatureRow(icon: "lock.shield.fill",
                                   title: "官方通道登录",
                                   detail: "在官方网页内完成验证，应用不接触账号密码")
                        FeatureRow(icon: "square.grid.2x2.fill",
                                   title: "设备原生列表",
                                   detail: "直接读取网页端设备数据，不再套官方页面")
                        FeatureRow(icon: "clock.arrow.circlepath",
                                   title: "云录像原生回放",
                                   detail: "直连云录像索引，独立播放器，无信息流干扰")
                        FeatureRow(icon: "waveform.path.ecg",
                                   title: "实时画面",
                                   detail: "FLV 流原生解码内核接入中")
                    }
                    .glassCard()

                    Button {
                        showLogin = true
                    } label: {
                        Label("登录 360 账号", systemImage: "person.crop.circle.badge.checkmark")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                    }
                    .buttonStyle(.glassProminent)
                    .tint(Palette.cyan)

                    Text("会话仅保存在本机，可在「我的」中随时退出。")
                        .font(.footnote)
                        .foregroundStyle(.tertiary)
                        .multilineTextAlignment(.center)
                }
                .padding(.bottom, 40)
            }
        }
        .sheet(isPresented: $showLogin) {
            LoginSheet()
        }
    }
}

struct LoginSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            JiaWebView(url: URL(string: "https://my.jia.360.cn/web/index")!,
                       onCookies: { cookies in
                           model.ingest(cookies: cookies)
                           if model.isLoggedIn { dismiss() }
                       })
            .ignoresSafeArea(edges: .bottom)
            .navigationTitle("登录 360 账号")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }
}