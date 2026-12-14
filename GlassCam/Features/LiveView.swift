import SwiftUI

enum LivePhase: Equatable {
    case connecting
    case playing
    case failed(String)
}

struct LiveView: View {
    let camera: Camera
    @Environment(\.dismiss) private var dismiss
    @State private var phase: LivePhase = .connecting
    @State private var ticket: LiveTicket?
    @State private var reloadToken = UUID()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if let ticket {
                PlayerSurface(ticket: ticket, phase: $phase)
                    .ignoresSafeArea()
            }

            VStack {
                topBar
                Spacer()
                if case .failed(let message) = phase {
                    errorCard(message)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
        }
        .task(id: reloadToken) {
            await load()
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

private struct PlayerSurface: UIViewRepresentable {
    let ticket: LiveTicket
    @Binding var phase: LivePhase

    final class Coordinator {
        var controller: GCPlayerController?
        var setPhase: ((LivePhase) -> Void)?
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> UIView {
        let container = UIView()
        container.backgroundColor = .black

        let controller = GCPlayerController(url: ticket.streamURL.absoluteString, key: ticket.playKey)
        let surface = controller.makeView(withFrame: container.bounds)
        surface.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        container.addSubview(surface)

        context.coordinator.controller = controller
        context.coordinator.setPhase = { newPhase in
            phase = newPhase
        }
        controller.onState = { [weak coordinator = context.coordinator] state in
            switch state {
            case "ready":
                coordinator?.setPhase?(.playing)
            case let value where value.hasPrefix("error:"):
                coordinator?.setPhase?(.failed("解码失败（\(value.dropFirst(6))）"))
            case "finished":
                coordinator?.setPhase?(.failed("画面已结束"))
            default:
                break
            }
        }
        controller.play()
        return container
    }

    func updateUIView(_ uiView: UIView, context: Context) {}

    static func dismantleUIView(_ uiView: UIView, coordinator: Coordinator) {
        coordinator.controller?.stop()
    }
}