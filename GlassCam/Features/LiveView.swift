import SwiftUI
import Combine
import UIKit

enum LivePhase: Equatable {
    case connecting
    case playing
    case failed(String)
}

struct LiveView: View {
    let camera: Camera
    @Environment(\.dismiss) private var dismiss
    @State private var phase: LivePhase = .connecting
    @State private var lastState = "idle"
    @State private var logLine = ""
    @State private var ticket: LiveTicket?
    @State private var reloadToken = UUID()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if let ticket {
                PlayerSurface(ticket: ticket, phase: $phase, lastState: $lastState)
                    .ignoresSafeArea()
            }

            VStack {
                topBar
                if phase == .connecting {
                    Text(stageText)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .glassEffect(.regular, in: Capsule())
                        .padding(.top, 2)
                }
                Spacer()
                if !logLine.isEmpty {
                    Text(logLine)
                        .font(.system(size: 8, weight: .regular, design: .monospaced))
                        .foregroundStyle(.tertiary)
                        .lineLimit(3)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 6)
                }
                if case .failed(let message) = phase {
                    errorCard(message)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("GCPlayerLog"))) { note in
            if let line = note.object as? String {
                logLine = String(line.prefix(300))
            }
        }
        .task(id: reloadToken) {
            await load()
        }
        .task(id: ticket?.streamURL.absoluteString) {
            guard ticket != nil else { return }
            try? await Task.sleep(for: .seconds(15))
            if phase == .connecting {
                phase = .failed("15 秒没出首帧（\(lastState)）")
            }
        }
    }

    private var stageText: String {
        guard ticket != nil else { return "正在获取播放地址…" }
        switch lastState {
        case "attached": return "播放器已挂载…"
        case "prepare_called": return "已发起连接…"
        case "prepared": return "已打开流，等待首帧…"
        case "ready": return "首帧已渲染"
        case "idle": return "正在初始化播放器…"
        default: return "播放器状态：\(lastState)"
        }
    }

    private var topBar: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(camera.title)
                    .font(.headline)
                Text(camera.sn)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if phase == .connecting {
                ProgressView().tint(Palette.cyan)
            } else if phase == .playing {
                Circle().fill(.green).frame(width: 7, height: 7)
            }
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.caption.weight(.bold))
                    .frame(width: 32, height: 32)
            }
            .glassEffect(.regular, in: Circle())
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func errorCard(_ message: String) -> some View {
        VStack(spacing: 10) {
            Image(systemName: "video.slash.fill")
                .font(.title2)
                .foregroundStyle(.orange)
            Text(message)
                .font(.footnote)
                .multilineTextAlignment(.center)
            Button("重试") {
                phase = .connecting
                reloadToken = UUID()
            }
            .buttonStyle(.glassProminent)
            .tint(Palette.cyan)
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .padding(.bottom, 24)
    }

    private func load() async {
        phase = .connecting
        do {
            ticket = try await JiaClient.shared.liveTicket(sn: camera.sn)
        } catch {
            phase = .failed(error.localizedDescription)
        }
    }
}

private final class PlayerHostView: UIView {
    var onAttach: (() -> Void)?
    private var fired = false

    override func didMoveToWindow() {
        super.didMoveToWindow()
        guard window != nil, !fired else { return }
        fired = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
            guard self?.window != nil else { return }
            self?.onAttach?()
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        subviews.first?.frame = bounds
    }
}

private struct PlayerSurface: UIViewRepresentable {
    let ticket: LiveTicket
    @Binding var phase: LivePhase
    @Binding var lastState: String

    final class Coordinator {
        var controller: GCPlayerController?
        var phase: Binding<LivePhase>?
        var lastState: Binding<String>?
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> UIView {
        let host = PlayerHostView()
        host.backgroundColor = .black

        let controller = GCPlayerController(url: ticket.streamURL.absoluteString, key: ticket.playKey)
        context.coordinator.controller = controller
        context.coordinator.phase = $phase
        context.coordinator.lastState = $lastState
        controller.onState = { [weak coordinator = context.coordinator] state in
            coordinator?.lastState?.wrappedValue = state
            switch state {
            case "ready":
                coordinator?.phase?.wrappedValue = .playing
            case let value where value.hasPrefix("error:"):
                coordinator?.phase?.wrappedValue = .failed("解码失败（\(value.dropFirst(6))）")
            case "finished":
                coordinator?.phase?.wrappedValue = .failed("画面已结束")
            default:
                break
            }
        }
        controller.attach(to: host)
        host.onAttach = { controller.play() }
        return host
    }

    func updateUIView(_ uiView: UIView, context: Context) {}

    static func dismantleUIView(_ uiView: UIView, coordinator: Coordinator) {
        coordinator.controller?.stop()
    }
}