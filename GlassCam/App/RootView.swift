import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        TabView(selection: $model.selectedTab) {
            Tab("设备", systemImage: "video.fill", value: 0) {
                DevicesView()
            }
            Tab("回放", systemImage: "play.rectangle.fill", value: 1) {
                PlaybackView()
            }
            Tab("我的", systemImage: "person.crop.circle", value: 2) {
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