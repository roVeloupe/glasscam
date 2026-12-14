import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @State private var confirmLogout = false
    @State private var newSN = ""

    var body: some View {
        NavigationStack {
            ZStack {
                AuroraBackground()

                ScrollView {
                    VStack(spacing: 16) {
                        HStack(spacing: 14) {
                            Image(systemName: "person.crop.circle.fill")
                                .font(.system(size: 40))
                                .foregroundStyle(Palette.cyan)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(model.isLoggedIn ? "已登录 360 账号" : "未登录")
                                    .font(.headline)
                                Text(model.isLoggedIn ? "会话 Cookie \(model.cookieCount) 条" : "登录后可同步设备与云录像")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                        .glassCard()

                        VStack(alignment: .leading, spacing: 12) {
                            SectionLabel(text: "设备序列号")
                            ForEach(model.knownSNs, id: \.self) { sn in
                                HStack {
                                    Image(systemName: "camera.fill")
                                        .font(.caption)
                                        .foregroundStyle(Palette.cyan)
                                    Text(sn).font(.subheadline.monospacedDigit())
                                    Spacer()
                                    Button {
                                        model.removeSN(sn)
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.caption)
                                            .foregroundStyle(.red.opacity(0.8))
                                    }
                                }
                                .padding(.vertical, 4)
                            }
                            if model.knownSNs.isEmpty {
                                Text("暂无。打开「设备」页后会自动收录，也可手动添加。")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            HStack(spacing: 10) {
                                TextField("手动添加序列号", text: $newSN)
                                    .keyboardType(.numberPad)
                                    .font(.subheadline)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 9)
                                    .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                Button("添加") {
                                    model.addSN(newSN)
                                    newSN = ""
                                }
                                .font(.subheadline.weight(.semibold))
                                .disabled(newSN.count < 8)
                            }
                        }
                        .glassCard()

                        VStack(alignment: .leading, spacing: 12) {
                            SectionLabel(text: "关于")
                            InfoRow(title: "版本", value: "0.1.0 (1)")
                            InfoRow(title: "界面", value: "iOS 26 · Liquid Glass")
                            InfoRow(title: "数据通道", value: "jia.360.cn / q2.jia.360.cn")
                            Text("实时画面由官方网页内核渲染；云录像为原生查询与播放。应用不含广告与推送。")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                        .glassCard()

                        Button(role: .destructive) {
                            confirmLogout = true
                        } label: {
                            Text("退出登录")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                        }
                        .buttonStyle(.glass)
                        .tint(.red)
                        .disabled(!model.isLoggedIn)
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 6)
                    .padding(.bottom, 28)
                }
            }
            .navigationTitle("我的")
            .toolbarBackground(.hidden, for: .navigationBar)
            .confirmationDialog("退出后将清除本机会话", isPresented: $confirmLogout, titleVisibility: .visible) {
                Button("退出登录", role: .destructive) {
                    Task { await model.logout() }
                }
                Button("取消", role: .cancel) {}
            }
        }
    }
}

struct InfoRow: View {
    let title: String
    let value: String

    var body: some View {
        HStack {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Spacer()
            Text(value).font(.caption.monospacedDigit()).foregroundStyle(.primary)
        }
    }
}