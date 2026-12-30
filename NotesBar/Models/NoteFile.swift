import Foundation

enum NoteSource: String, Codable {
    case obsidian
    case appleNotes
}

enum SortOption: String, CaseIterable, Codable {
    case nameAsc = "Name (A-Z)"
    case nameDesc = "Name (Z-A)"
    case dateDesc = "Date Modified (Newest)"
    case dateAsc = "Date Modified (Oldest)"
}

struct NoteFile: Identifiable, Hashable {
    let id: String
    let name: String
    let path: String
    let relativePath: String
    let isDirectory: Bool
    var children: [NoteFile]?
    var source: NoteSource = .obsidian
    var modificationDate: Date? = nil

    init(id: String = UUID().uuidString, name: String, path: String, relativePath: String, isDirectory: Bool, children: [NoteFile]? = nil, source: NoteSource = .obsidian, modificationDate: Date? = nil) {
        self.id = id
        self.name = name
        self.path = path
        self.relativePath = relativePath
        self.isDirectory = isDirectory
        self.children = children
        self.source = source
        self.modificationDate = modificationDate
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: NoteFile, rhs: NoteFile) -> Bool {
        lhs.id == rhs.id
    }
}
