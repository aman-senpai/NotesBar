import Foundation
import AppKit

class AppleNotesManager {
    static let shared = AppleNotesManager()
    
    private var isFetching = false
    private var pendingCompletions: [([NoteFile]) -> Void] = []
    
    func fetchNotes(completion: @escaping ([NoteFile]) -> Void) {
        pendingCompletions.append(completion)
        
        // Prevent concurrent fetches
        guard !isFetching else { return }
        isFetching = true
        
        performFetch { notes in
            self.finishFetching(with: notes)
        }
    }

    private func finishFetching(with notes: [NoteFile]) {
        self.isFetching = false
        let completions = self.pendingCompletions
        self.pendingCompletions.removeAll()
        for completion in completions {
            completion(notes)
        }
    }
    
    // Run Automation outside the UI process. Only static JavaScript is executed.
    // A note identifier is an argument and never interpolated into source code.
    private func run(_ operation: String, id: String = "", completion: @escaping (String?) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            guard let url = Bundle.main.url(forResource: "NotesAutomation", withExtension: "txt") else {
                DispatchQueue.main.async {
                    NotificationCenter.default.post(name: .appleNotesFetchFailed, object: "Notes automation is missing. Reinstall NotesBar.")
                    completion(nil)
                }
                return
            }
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
            process.arguments = ["-l", "JavaScript", url.path, operation, id]
            let output = Pipe()
            process.standardOutput = output
            process.standardError = FileHandle.nullDevice
            do {
                try process.run()
                let data = output.fileHandleForReading.readDataToEndOfFile()
                process.waitUntilExit()
                guard process.terminationStatus == 0 else { throw CocoaError(.executableLoad) }
                let reply = try JSONDecoder().decode(NotesReply.self, from: data)
                DispatchQueue.main.async {
                    if let error = reply.error {
                        NotificationCenter.default.post(name: NotesReply.notification(for: error),
                            object: "Notes couldn't complete this request. Open Notes, check your account and retry.")
                    }
                    completion(reply.value)
                }
            } catch {
                DispatchQueue.main.async {
                    NotificationCenter.default.post(name: .appleNotesFetchFailed, object: "Couldn’t communicate with Notes. Open Notes and retry.")
                    completion(nil)
                }
            }
        }
    }

    private func performFetch(completion: @escaping ([NoteFile]) -> Void) {
        run("list") { output in
            guard let output else { completion([]); return }
            do {
                completion(try NotesReply.folders(from: Data(output.utf8)))
            } catch {
                NotificationCenter.default.post(name: .appleNotesFetchFailed, object: "Notes returned an unreadable list. Please retry.")
                completion([])
            }
        }
    }

    func fetchNoteBody(id: String, completion: @escaping (String) -> Void) {
        run("body", id: id) { completion($0 ?? "Error loading note.") }
    }

    func openNoteInNotesApp(id: String) {
        run("open", id: id) { _ in }
    }

    func createNewNote() {
        run("create") { result in
            if result != nil {
                NotificationCenter.default.post(name: Notification.Name("RefreshVaultFiles"), object: nil)
            }
        }
    }
}
