import AVKit
import SwiftUI

struct PlaybackView: View {
    @Environment(AppModel.self) private var model
    @State private var playing: CloudEvent?
    @State private var showAddSN = false
    @State private var newSN = ""

    var body: some View {
        @Bindable var model = model

        NavigationStack {
            ZStack {
                AuroraBackground()

                PageScroll {
                    VStack(spacing: 16) {
                        VStack(spacing: 14) {
                            HStack {
                                SectionLabel(text: "云录像")
                                Spacer()
                                Button {
                                    showAddSN = true
                                } label: {
                                    Image(systemName: "plus")
                                        .font(.caption.weight(.bold))
                                        .frame(width: 28, height: 28)
                                }
                                .glassEffect(.regular, in: Circle())
                            }

                            HStack(spacing: 12) {
                                Menu {
                                    if model.cameras.isEmpty {
                                        Text("暂无设备")
                                    } else {
                                        ForEach(model.cameras) { camera in
                                            Button("\(camera.title) · \(camera.sn)") { model.selectedSN = camera.sn }
                                        }
                                    }
                                } label: {
                                    HStack(spacing: 8) {
                                        Image(systemName: "camera.fill")
                                            .font(.caption)
                                        Text(model.selectedSN.isEmpty ? "选择设备" : model.selectedSN)
                                            .font(.subheadline.weight(.medium))
                                            .lineLimit(1)
                                        Image(systemName: "chevron.up.chevron.down")
                                            .font(.caption2)
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 10)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                }

                                DatePicker("", selection: $model.lastQueryDay, displayedComponents: .date)
                                    .labelsHidden()
                                    .datePickerStyle(.compact)
                            }

                            Button {
                                Task { await model.loadEvents() }
                            } label: {
                                HStack(spacing: 8) {
                                    if model.isLoading {
                                        ProgressView().tint(.black)
                                    }
                                    Text(model.isLoading ? "查询中" : "查询当天录像")
                                        .font(.subheadline.weight(.semibold))
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                            }
                            .buttonStyle(.glassProminent)
                            .tint(Palette.cyan)
                            .disabled(model.isLoading || model.selectedSN.isEmpty)
                        }
                        .glassCard()

                        if let error = model.errorText {
                            HStack(alignment: .top, spacing: 10) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundStyle(.orange)
                                Text(error)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                                Spacer(minLength: 0)
                            }
                            .glassCard(radius: 18)
                        }

                        if model.events.isEmpty {
                            VStack(spacing: 10) {
                                Image(systemName: "film.stack")
                                    .font(.system(size: 34, weight: .light))
                                    .foregroundStyle(.tertiary)
                                Text(model.selectedCamera?.cloudStatus == 0 ? "这台设备没开通云存储" : "当天没有云录像")
                                    .font(.subheadline.weight(.medium))
                                Text(model.selectedCamera?.cloudStatus == 0
                                     ? "云录像需要开通云存储套餐；本机不伪造录像列表。"
                                     : "设备当天无事件，或接口暂不可用。")
                                    .font(.caption)
                                    .foregroundStyle(.tertiary)
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 34)
                            .glassCard()
                        } else {
                            LazyVStack(spacing: 12) {
                                ForEach(model.events) { event in
                                    Button {
                                        playing = event
                                    } label: {
                                        EventRow(event: event)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    .padding(.bottom, 26)
                }
            }
            .navigationTitle("回放")
            .toolbarBackground(.hidden, for: .navigationBar)
            .onAppear {
                if model.selectedSN.isEmpty {
                    model.selectedSN = model.knownSNs.first ?? ""
                }
            }
            .sheet(item: $playing) { event in
                PlayerSheet(event: event)
            }
            .sheet(isPresented: $showAddSN) {
                AddSNSheet(newSN: $newSN) {
                    model.addSN(newSN)
                    if model.selectedSN.isEmpty { model.selectedSN = newSN }
                    newSN = ""
                }
            }
        }
    }
}

struct EventRow: View {
    let event: CloudEvent

    var body: some View {
        HStack(spacing: 14) {
            Group {
                if let cover = event.cover, let url = URL(string: cover) {
                    AsyncImage(url: url) { image in
                        image.resizable().scaledToFill()
                    } placeholder: {
                        Rectangle().fill(.white.opacity(0.06))
                    }
                } else {
                    Rectangle()
                        .fill(.white.opacity(0.06))
                        .overlay(Image(systemName: "video").foregroundStyle(.tertiary))
                }
            }
            .frame(width: 92, height: 62)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 5) {
                Text(timeText)
                    .font(.subheadline.weight(.semibold))
                HStack(spacing: 10) {
                    Label("\(event.duration)s", systemImage: "clock")
                    Label(sizeText, systemImage: "externaldrive")
                }
                .font(.caption2)
                .foregroundStyle(.secondary)
                .labelStyle(.titleAndIcon)
            }
            Spacer(minLength: 0)
            Image(systemName: "play.circle.fill")
                .font(.title3)
                .foregroundStyle(Palette.cyan)
        }
        .padding(12)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var timeText: String {
        guard let date = event.time else { return "未知时间" }
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f.string(from: date)
    }

    private var sizeText: String {
        let mb = Double(event.size) / 1024.0 / 1024.0
        return mb > 0 ? String(format: "%.1f MB", mb) : "—"
    }
}

struct PlayerSheet: View {
    let event: CloudEvent
    @Environment(\.dismiss) private var dismiss
    @State private var player: AVPlayer?

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                if let player {
                    VideoPlayer(player: player)
                        .ignoresSafeArea()
                } else {
                    VStack(spacing: 10) {
                        Image(systemName: "video.slash")
                            .font(.largeTitle)
                        Text("这条录像没有可用的播放地址")
                            .font(.footnote)
                    }
                    .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("回放")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
        }
        .onAppear {
            guard let hls = event.hls, let url = URL(string: hls) else { return }
            let player = AVPlayer(url: url)
            self.player = player
            player.play()
        }
        .onDisappear {
            player?.pause()
            player = nil
        }
    }
}

struct AddSNSheet: View {
    @Binding var newSN: String
    var onAdd: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                AuroraBackground()
                VStack(spacing: 16) {
                    TextField("设备序列号，例如 36073724035", text: $newSN)
                        .keyboardType(.numberPad)
                        .textFieldStyle(.plain)
                        .padding(14)
                        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                    Button {
                        onAdd()
                        dismiss()
                    } label: {
                        Text("添加")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.glassProminent)
                    .tint(Palette.cyan)
                    .disabled(newSN.count < 8)

                    Spacer()
                }
                .padding(20)
            }
            .navigationTitle("添加设备")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("取消") { dismiss() }
                }
            }
        }
    }
}