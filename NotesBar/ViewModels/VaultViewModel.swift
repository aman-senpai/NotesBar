import Foundation
import Combine
import AppKit

class VaultViewModel: ObservableObject {
    @Published var currentVault: VaultSettings?
    @Published var savedVaults: [VaultSettings] = []
    @Published var isVaultSelected: Bool = false
    
    private var activeURL: URL?
    private let appleSearchKey = "includeAppleNotesInSearch"
    deinit { activeURL?.stopAccessingSecurityScopedResource() }

    private var cachedNotes: [NoteFile] = []
    
    static let appleNotesVaultId = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
    var appleNotesVault: VaultSettings {
        VaultSettings(path: "apple-notes", name: "Apple Notes", type: .appleNotes)
    }
    
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        loadVaultSettings()
    }
    
    func loadVaultSettings() {
        savedVaults = VaultSettings.loadFromDefaults()
        
        // Try to restore the last used vault
        if let lastVaultId = UserDefaults.standard.string(forKey: "lastUsedVaultId"),
           let uuid = UUID(uuidString: lastVaultId) {
            if uuid == Self.appleNotesVaultId {
                switchToVault(appleNotesVault)
            } else if let lastVault = savedVaults.first(where: { $0.id == uuid }) {
                switchToVault(lastVault)
            }
        } else if let firstVault = savedVaults.first {
            switchToVault(firstVault)
        }
    }
    
    func switchToVault(_ selection: VaultSettings) {
        var vault = selection
        var nextURL: URL?
        if vault.type == .appleNotes {
            UserDefaults.standard.set(true, forKey: appleSearchKey)
        } else {
            guard let data = vault.bookmarkData else { return }
            do {
                var stale = false
                let url = try URL(resolvingBookmarkData: data, options: [.withSecurityScope],
                                  relativeTo: nil, bookmarkDataIsStale: &stale)
                guard url.startAccessingSecurityScopedResource() else { throw CocoaError(.fileReadNoPermission) }
                nextURL = url
                if stale || vault.path != url.path {
                    vault.path = url.path
                    vault.bookmarkData = try url.bookmarkData(options: [.withSecurityScope],
                                                              includingResourceValuesForKeys: nil, relativeTo: nil)
                    vault.saveToDefaults()
                    savedVaults = VaultSettings.loadFromDefaults()
                }
            } catch {
                nextURL?.stopAccessingSecurityScopedResource()
                vaultAccessError = "Select this folder again to restore access."
                return
            }
        }
        activeURL?.stopAccessingSecurityScopedResource()
        activeURL = nextURL
        vaultAccessError = nil
        currentVault = vault
        isVaultSelected = true
        let id = vault.type == .appleNotes ? Self.appleNotesVaultId : vault.id
        UserDefaults.standard.set(id.uuidString, forKey: "lastUsedVaultId")
        NotificationCenter.default.post(name: Notification.Name("RefreshVaultFiles"), object: nil)
    }

    @Published var vaultAccessError: String?

    func selectVault() {
        let openPanel = NSOpenPanel()
        openPanel.canChooseDirectories = true
        openPanel.canChooseFiles = false
        openPanel.allowsMultipleSelection = false
        openPanel.message = "Select your Obsidian vault folder"
        openPanel.prompt = "Select"
        
        if openPanel.runModal() == .OK {
            guard let url = openPanel.url else { return }
            
            do {
                let bookmarkData = try url.bookmarkData(
                    options: [URL.BookmarkCreationOptions.withSecurityScope],
                    includingResourceValuesForKeys: nil,
                    relativeTo: nil
                )
                
                var vaultSettings = VaultSettings(path: url.path, name: url.lastPathComponent)
                vaultSettings.bookmarkData = bookmarkData
                vaultSettings.saveToDefaults()
                
                savedVaults = VaultSettings.loadFromDefaults()
                switchToVault(vaultSettings)
            } catch {
                print("Error creating bookmark: \(error.localizedDescription)")
            }
        }
    }
    
    func removeVault(_ vault: VaultSettings) {
        if let index = savedVaults.firstIndex(where: { $0.id == vault.id }) {
            savedVaults.remove(at: index)
            UserDefaults.standard.removeObject(forKey: "vaultBookmark_\(vault.id.uuidString)")
            cachedNotes.removeAll()
            SpotlightManager.shared.clearIndex()
            
            // If we're removing the current vault, switch to another one if available
            if currentVault?.id == vault.id {
                activeURL?.stopAccessingSecurityScopedResource()
                activeURL = nil
                currentVault = nil
                isVaultSelected = false
                UserDefaults.standard.removeObject(forKey: "lastUsedVaultId")
                if let nextVault = savedVaults.first {
                    switchToVault(nextVault)
                }
            }
            
            // Save the updated vault list
            do {
                let encoder = JSONEncoder()
                let data = try encoder.encode(savedVaults)
                UserDefaults.standard.set(data, forKey: "savedVaults")
            } catch {
                print("Error saving vaults: \(error)")
            }
        }
    }
    
    func fetchAllNotes(completion: @escaping ([NoteFile]) -> Void) {
        var allNotes: [NoteFile] = []
        let group = DispatchGroup()
        let queue = DispatchQueue(label: "com.notesbar.search", attributes: .concurrent)
        
        let lock = NSLock()
        
        // 1. Fetch Obsidian notes
        for vault in savedVaults {
            if vault.type == .obsidian {
                group.enter()
                queue.async {
                    let files = self.loadObsidianVault(vault)
                    lock.lock()
                    allNotes.append(contentsOf: files)
                    lock.unlock()
                    group.leave()
                }
            }
        }
        
        // Avoid prompting for Automation when only local vaults are in use.
        if UserDefaults.standard.bool(forKey: appleSearchKey) {
            group.enter()
            AppleNotesManager.shared.fetchNotes { notes in
                lock.lock()
                allNotes.append(contentsOf: notes)
                lock.unlock()
                group.leave()
            }
        }

        group.notify(queue: .main) {
            // Flatten files and filter out directories
            var flatFiles: [NoteFile] = []
            func flatten(_ files: [NoteFile]) {
                for file in files {
                    if file.isDirectory {
                        if let children = file.children { flatten(children) }
                    } else {
                        flatFiles.append(file)
                    }
                }
            }
            flatten(allNotes)
            self.cachedNotes = flatFiles
            
            // Index notes for Spotlight
            SpotlightManager.shared.indexNotes(flatFiles)
            
            completion(flatFiles)
        }
    }
    
    func findNote(byId id: String, completion: @escaping (NoteFile?) -> Void) {
        // Try cache first for instant response
        if let cached = cachedNotes.first(where: { $0.id == id }) {
            completion(cached)
            return
        }
        
        fetchAllNotes { notes in
            let note = notes.first { $0.id == id }
            completion(note)
        }
    }
    
    func openNote(_ note: NoteFile) {
        if note.source == .appleNotes {
            AppleNotesManager.shared.openNoteInNotesApp(id: note.id)
        } else {
            guard let vault = savedVaults.first(where: { note.path.hasPrefix($0.path + "/") }) else { return }
            if vault.id != currentVault?.id { switchToVault(vault) }
            guard currentVault?.id == vault.id else { return }
            FloatingWindowManager.shared.openFloatingWindow(for: note, vaultViewModel: self)
        }
    }
    
    private func loadObsidianVault(_ vault: VaultSettings) -> [NoteFile] {
        let fileManager = FileManager.default
        var stale = false
        guard let data = vault.bookmarkData,
              let vaultURL = try? URL(resolvingBookmarkData: data, options: [.withSecurityScope],
                                      relativeTo: nil, bookmarkDataIsStale: &stale),
              vaultURL.startAccessingSecurityScopedResource() else { return [] }
        defer { vaultURL.stopAccessingSecurityScopedResource() }

        func loadDirectoryContents(at url: URL, relativePath: String = "") -> [NoteFile] {
            var files: [NoteFile] = []
            do {
                let contents = try fileManager.contentsOfDirectory(at: url, includingPropertiesForKeys: [.isDirectoryKey, .contentModificationDateKey])
                for itemURL in contents {
                    let isDirectory = (try? itemURL.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory ?? false
                    let modificationDate = (try? itemURL.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
                    
                    if itemURL.lastPathComponent.hasPrefix(".") { continue }
                    
                    let itemRelativePath = relativePath.isEmpty ? itemURL.lastPathComponent : (relativePath as NSString).appendingPathComponent(itemURL.lastPathComponent)
                    
                    if isDirectory {
                        let children = loadDirectoryContents(at: itemURL, relativePath: itemRelativePath)
                        let folder = NoteFile(id: itemURL.path, name: itemURL.lastPathComponent, path: itemURL.path, relativePath: itemRelativePath, isDirectory: true, children: children, source: .obsidian, modificationDate: modificationDate)
                        files.append(folder)
                    } else {
                        let file = NoteFile(id: itemURL.path, name: itemURL.lastPathComponent, path: itemURL.path, relativePath: itemRelativePath, isDirectory: false, children: nil, source: .obsidian, modificationDate: modificationDate)
                        files.append(file)
                    }
                }
            } catch { }
            return files
        }
        
        return loadDirectoryContents(at: vaultURL)
    }
} 
