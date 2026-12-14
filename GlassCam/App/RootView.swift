import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        TabView {
            Tab("设备", systemImage: "video.fill") {
                DevicesView()
            }
            Tab("回放", systemImage: "play.rectangle.fill") {
                PlaybackView()
            }
            Tab("我的", systemImage: "person.crop.circle") {
                SettingsView()
            }
        }
        .tint(Palette.cyan)
        .tabBarMinimizeBehavior(.onScrollDown)
        .task {
            await model.bootstrap()
        }
    }
}