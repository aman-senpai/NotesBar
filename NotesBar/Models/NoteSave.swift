import Foundation

enum NoteSave {
    static func write(_ content: String, to url: URL, original: Data) throws -> Data {
        guard try Data(contentsOf: url) == original else {
            throw NSError(domain: "NotesBar", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "The note changed on disk. Copy your edits and reopen the note."
            ])
        }
        let useCRLF = original.range(of: Data([13, 10])) != nil
        let data = Data((useCRLF ? content.replacingOccurrences(of: "\n", with: "\r\n") : content).utf8)
        try data.write(to: url, options: .atomic)
        return data
    }
}

extension NoteSave {
    static func toggle(_ content: String, line: Int, checked: Bool) -> String? {
        var lines = content.components(separatedBy: "\n")
        guard lines.indices.contains(line),
              let prefix = lines[line].range(of: #"^\s*[-*]\s+\[[ xX]\]"#, options: .regularExpression) else { return nil }
        let index = lines[line].index(prefix.upperBound, offsetBy: -2)
        lines[line].replaceSubrange(index...index, with: checked ? "x" : " ")
        return lines.joined(separator: "\n")
    }
}
