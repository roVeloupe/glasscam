import SwiftUI

struct DevicesView: View {
    @Environment(AppModel.self) private var model
    @State private var selected: Camera?

    private let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                AuroraBackground()

                if model.isLoggedIn {
                    content
                } else {
                    LoginView()
                }
            }
            .navigationTitle("设备")
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar(model.isLoggedIn ? .visible : .hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await model.loadDevices() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .disabled(model.isLoadingDevices)
                    .opacity(model.isLoggedIn ? 1 : 0)
                }
            }
        }
        .task(id: model.isLoggedIn) {
            if model.isLoggedIn { await model.loadDevices() }
        }
        .sheet(item: $selected) { camera in
            DeviceDetailView(camera: camera)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
    }

    private var content: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("我的摄像机")
                            .font(.title3.weight(.bold))
                        Text(model.cameras.isEmpty ? "正在同步设备" : "\(model.cameras.count) 台设备 · \(onlineCount) 台在线")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if model.isLoadingDevices {
                        ProgressView().tint(Palette.cyan)
                    }
                }
                .padding(.horizontal, 2)

                if let error = model.deviceError {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                        Text(error)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        Spacer(minLength: 0)
                    }
                    .glassCard(radius: 18)
                }

                if model.cameras.isEmpty && !model.isLoadingDevices {
                    emptyState
                } else {
                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(model.cameras) { camera in
                            Button {
                                selected = camera
                            } label: {
                                CameraCard(camera: camera)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 30)
        }
        .refreshable {
            await model.loadDevices()
        }
    }

    private var onlineCount: Int {
        model.cameras.filter(\.online).count
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "video.slash")
                .font(.system(size: 36, weight: .light))
                .foregroundStyle(.tertiary)
            Text(model.deviceError == nil ? "还没有摄像机" : "设备加载失败")
                .font(.subheadline.weight(.semibold))
            Text("下拉刷新，或到「我的」里重新登录。")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .glassCard()
    }
}

struct CameraCard: View {
    let camera: Camera

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topLeading) {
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
                            .overlay(
                                Image(systemName: "video")
                                    .font(.title2)
                                    .foregroundStyle(.tertiary)
                            )
                    }
                }
                .frame(height: 112)
                .frame(maxWidth: .infinity)
                .clipped()

                LinearGradient(colors: [.black.opacity(0.45), .clear],
                               startPoint: .top, endPoint: .center)
                    .frame(height: 112)

                HStack(spacing: 5) {
                    Circle()
                        .fill(camera.online ? Color.green : Color.gray)
                        .frame(width: 6, height: 6)
                    Text(camera.online ? "在线" : "离线")
                        .font(.caption2.weight(.semibold))
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .glassEffect(.regular, in: Capsule())
                .padding(9)
            }
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(camera.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                Text(camera.model.isEmpty ? camera.sn : "\(camera.model) · \(camera.sn)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .padding(.top, 10)
            .padding(.horizontal, 4)
        }
        .padding(10)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}