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
        sdSize > 0 ? ByteCountFormatter.string(fromByteCount: sdSize, countStyle: .file) : "无 SD 录像"
    }
}