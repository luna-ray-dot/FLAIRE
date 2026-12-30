import Foundation

public struct Reports {
    let folder: URL
    public init(folder: URL) { self.folder = folder }

    /// The text of one report; the name comes from the request.
    public func read(_ name: String) throws -> String {
        let wanted = name.trimmingCharacters(in: .whitespaces)
        return try String(contentsOf: folder.appendingPathComponent(wanted), encoding: .utf8)
    }

    func title(_ name: String) -> String { (name as NSString).deletingPathExtension.capitalized }
}
