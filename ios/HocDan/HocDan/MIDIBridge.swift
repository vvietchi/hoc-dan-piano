import CoreMIDI
import Foundation

/// Nhận tín hiệu từ mọi đàn MIDI đang nối (USB hoặc Bluetooth) và chuyển cho trang web.
final class MIDIBridge {
    struct Source { let id: String; let name: String; let manufacturer: String }

    var onMessage: ((String, [UInt8]) -> Void)?
    var onChange: (() -> Void)?

    private var client = MIDIClientRef()
    private var port = MIDIPortRef()
    private var connected: [MIDIEndpointRef] = []
    private var ids: [String] = []   // chỉ số + 1 được gửi kèm mỗi gói tin

    init() {
        MIDIClientCreateWithBlock("HocDan" as CFString, &client) { [weak self] _ in
            DispatchQueue.main.async { self?.connectAll(); self?.onChange?() }
        }
        MIDIInputPortCreateWithBlock(client, "HocDanIn" as CFString, &port) { [weak self] list, refCon in
            guard let self else { return }
            let idx = Int(bitPattern: refCon) - 1
            var out: [[UInt8]] = []
            for packet in list.unsafeSequence() {
                let len = min(Int(packet.pointee.length), 256)
                let bytes = withUnsafeBytes(of: packet.pointee.data) { Array($0.prefix(len)) }
                out.append(contentsOf: Self.split(bytes))
            }
            DispatchQueue.main.async {
                guard idx >= 0, idx < self.ids.count else { return }
                let id = self.ids[idx]
                out.forEach { self.onMessage?(id, $0) }
            }
        }
        connectAll()
    }

    /// Tách một gói có thể chứa nhiều thông điệp (bỏ qua SysEx và tín hiệu đồng hồ).
    private static func split(_ b: [UInt8]) -> [[UInt8]] {
        var res: [[UInt8]] = []; var i = 0; var running: UInt8 = 0
        while i < b.count {
            var s = b[i]
            if s >= 0xF0 { i += 1; continue }
            if s < 0x80 { s = running } else { running = s; i += 1 }
            if s == 0 { i += 1; continue }
            let n = (s & 0xF0 == 0xC0 || s & 0xF0 == 0xD0) ? 1 : 2
            guard i + n <= b.count else { break }
            res.append([s] + Array(b[i..<(i + n)])); i += n
        }
        return res
    }

    func connectAll() {
        connected.forEach { MIDIPortDisconnectSource(port, $0) }
        connected = []; ids = []
        for i in 0..<MIDIGetNumberOfSources() {
            let src = MIDIGetSource(i)
            ids.append(Self.uid(src))
            MIDIPortConnectSource(port, src, UnsafeMutableRawPointer(bitPattern: ids.count))
            connected.append(src)
        }
    }

    func sources() -> [Source] {
        (0..<MIDIGetNumberOfSources()).map { i in
            let src = MIDIGetSource(i)
            return Source(id: Self.uid(src), name: Self.str(src, kMIDIPropertyDisplayName) ?? "Đàn MIDI",
                          manufacturer: Self.str(src, kMIDIPropertyManufacturer) ?? "")
        }
    }

    private static func uid(_ e: MIDIEndpointRef) -> String {
        var v: Int32 = 0; MIDIObjectGetIntegerProperty(e, kMIDIPropertyUniqueID, &v); return String(v)
    }
    private static func str(_ e: MIDIEndpointRef, _ key: CFString) -> String? {
        var s: Unmanaged<CFString>?
        guard MIDIObjectGetStringProperty(e, key, &s) == noErr, let v = s?.takeRetainedValue() else { return nil }
        return v as String
    }
}
