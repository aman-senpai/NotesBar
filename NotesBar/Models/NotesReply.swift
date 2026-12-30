import Foundation

extension Notification.Name {
    static let appleNotesPermissionDenied = Notification.Name("appleNotesPermissionDenied")
    static let appleNotesFetchFailed = Notification.Name("appleNotesFetchFailed")
}

struct NotesReply: Decodable {
    let error: Int?
    let value: String?

    static func notification(for code: Int) -> Notification.Name {
        [-1743, -1744, -1750].contains(code) ? .appleNotesPermissionDenied : .appleNotesFetchFailed
    }

    private struct Row: Decodable {
        let accountID, account, folderID, folder, id, title: String
        let modified: Double
    }

    static func folders(from data: Data) throws -> [NoteFile] {
        let rows = try JSONDecoder().decode([Row].self, from: data)
        var seen = Set<String>()
        let unique = rows.filter { seen.insert($0.id).inserted }
        let grouped = Dictionary(grouping: unique) { [$0.accountID, $0.folderID] }
        return grouped.values.compactMap { group -> NoteFile? in
            guard let first = group.first else { return nil }
            let path = first.account + " / " + first.folder
            let key = "folder-\(first.accountID.utf8.count)-\(first.accountID)\(first.folderID)"
            let children = group.map { row in
                NoteFile(id: row.id, name: row.title, path: row.id, relativePath: path + "/" + row.title,
                         isDirectory: false, source: .appleNotes, modificationDate: Date(timeIntervalSince1970: row.modified))
            }.sorted(by: ordered)
            return NoteFile(id: key, name: path, path: key, relativePath: path, isDirectory: true,
                            children: children, source: .appleNotes)
        }.sorted(by: ordered)
    }

    private static func ordered(_ lhs: NoteFile, _ rhs: NoteFile) -> Bool {
        let order = lhs.name.localizedCaseInsensitiveCompare(rhs.name)
        return order == .orderedSame ? lhs.id < rhs.id : order == .orderedAscending
    }
}
