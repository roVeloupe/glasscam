import Foundation

struct Camera: Identifiable, Hashable {
    let sn: String
    let title: String
    let model: String
    let thumbnail: String?
    let online: Bool
    let cloudStatus: Int
    let sdSize: Int64

    var id: String { sn }

    var coverURL: URL? {
        guard let thumbnail, !thumbnail.isEmpty else { return nil }
        return URL(string: thumbnail)
    }

    var cloudText: String {
        cloudStatus == 0 ? "未开通云存储" : "云存储已开通"
    }

    var sdText: String {
        guard sdSize > 0 else { return "待设备上报" }
        return ByteCountFormatter.string(fromByteCount: sdSize, countStyle: .file)
    }
}