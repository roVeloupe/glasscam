import Foundation

struct CloudEvent: Identifiable, Hashable {
    let id: String
    let sn: String
    let time: Date?
    let duration: Int
    let hls: String?
    let playKey: String?
    let cover: String?
    let size: Int

    static func parse(_ raw: [String: Any], fallbackSN: String) -> CloudEvent? {
        guard let eid = stringValue(raw["eventId"]), !eid.isEmpty else { return nil }
        let sn = stringValue(raw["sn"]) ?? fallbackSN
        let ms = doubleValue(raw["eventTime"]) ?? 0
        let date: Date?
        if ms > 1_000_000_000_000 {
            date = Date(timeIntervalSince1970: ms / 1000)
        } else if ms > 0 {
            date = Date(timeIntervalSince1970: ms)
        } else {
            date = nil
        }
        return CloudEvent(
            id: eid,
            sn: sn,
            time: date,
            duration: Int(doubleValue(raw["eventDuration"]) ?? 0),
            hls: stringValue(raw["eventHls"]),
            playKey: stringValue(raw["playKey"]),
            cover: stringValue(raw["eventCover"]),
            size: Int(doubleValue(raw["size"]) ?? 0)
        )
    }

    private static func stringValue(_ any: Any?) -> String? {
        if let s = any as? String { return s }
        if let n = any as? NSNumber { return n.stringValue }
        return nil
    }

    private static func doubleValue(_ any: Any?) -> Double? {
        if let n = any as? NSNumber { return n.doubleValue }
        if let s = any as? String { return Double(s) }
        return nil
    }
}