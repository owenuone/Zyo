import AppKit

/// 剪贴板内容的副本：结束 pboard 会丢剪贴板，结束前保存、之后写回
@MainActor
struct Clipboard {
    private let items: [[NSPasteboard.PasteboardType: Data]]

    static func save() -> Clipboard {
        let items = (NSPasteboard.general.pasteboardItems ?? []).map { item in
            Dictionary(uniqueKeysWithValues: item.types.compactMap { type in
                item.data(forType: type).map { (type, $0) }
            })
        }
        return Clipboard(items: items.filter { !$0.isEmpty })
    }

    func restore() {
        guard !items.isEmpty else { return }
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.writeObjects(items.map { data in
            let item = NSPasteboardItem()
            for (type, value) in data {
                item.setData(value, forType: type)
            }
            return item
        })
    }
}
