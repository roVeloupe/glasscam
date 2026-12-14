import SwiftUI
import UIKit

struct DeviceDetailView: View {
    let camera: Camera
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var showLiveNote = false

    var body: some View {
        NavigationStack {
            ZStack {
                AuroraBackground()

                ScrollView {
                    VStack(spacing: 16) {
                        coverCard
                        actionCard
                        infoCard
                    }
                    .frame(width: max(UIScreen.main.bounds.width - 36, 1))
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle(camera.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
            .sheet(isPresented: $showLiveNote) {
                LiveNoteView()
                    .presentationDetents([.medium])
            }
        }
    }

    private var coverCard: some View {
        VStack(spacing: 0) {
            Group {
                if let url = camera.coverURL {
                    AsyncImage(url: url) { image in
                        image.resizable().scaledToFill()
                    } placeholder: {
                        Rectangle().fill(.white.opacity(0.06))
                    }
                } else {
                    Rectangle()
                        .fill(.white.opacity(0.06))
                        .overlay(Image(systemName: "video").font(.largeTitle).foregroundStyle(.tertiary))
                }
            }
            .frame(height: 200)
            .frame(maxWidth: .infinity)
            .clipped()

            HStack(spacing: 8) {
                Circle()
                    .fill(camera.online ? Color.green : Color.gray)
                    .frame(width: 7, height: 7)
                Text(camera.online ? "在线" : "离线")
                    .font(.caption.weight(.semibold))
                Spacer()
                Text(camera.model)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
        }
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var actionCard: some View {
        HStack(spacing: 12) {
            Button {
                model.selectedSN = camera.sn
                model.selectedTab = 1
                dismiss()
            } label: {
                Label("云录像", systemImage: "play.rectangle.fill")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.glassProminent)
            .tint(Palette.cyan)

            Button {
                showLiveNote = true
            } label: {
                Label("实时画面", systemImage: "video.fill")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.glass)
        }
        .glassCard(radius: 20)
    }

    private var infoCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel(text: "设备信息")
            InfoRow(title: "序列号", value: camera.sn)
            InfoRow(title: "型号", value: camera.model.isEmpty ? "—" : camera.model)
            InfoRow(title: "云存储", value: camera.cloudText)
            InfoRow(title: "SD 卡", value: camera.sdText)
        }
        .glassCard()
    }
}

struct LiveNoteView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                AuroraBackground()
                VStack(spacing: 14) {
                    Image(systemName: "film.stack")
                        .font(.system(size: 34, weight: .light))
                        .foregroundStyle(Palette.cyan)
                    Text("实时画面正在接入")
                        .font(.headline)
                    Text("网页端走的是 /app/playV2 返回的 HTTP-FLV，私有设备的流用 playKey 做 AES 解密。iOS 没有现成的 FLV + AES 播放器，正在接原生解码。当前版本先完成设备与云录像。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    Button("知道了") { dismiss() }
                        .buttonStyle(.glass)
                        .padding(.top, 4)
                }
                .padding(24)
            }
            .navigationTitle("实时画面")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}