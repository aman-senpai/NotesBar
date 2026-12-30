function run() {
    const fakeNote = (id, title) => ({id: () => id, name: () => title, modificationDate: () => new Date(4000)});
    const folder = (id, name, notes, children = []) => ({id: () => id, name: () => name, folders: () => children, notes: () => notes});
    const account = (id, folders) => ({id: () => id, name: () => id, folders: () => folders});
    const note = fakeNote("id1", "First|||\nline");
    const nested = folder("nested", "Deep", [fakeNote("id2", "Two")]);
    return listNotes({ accounts: () => [
        account("Home", [folder("shared", "Notes", [note, note], [nested]), nested,
                         folder("trash", "Recently Deleted", [fakeNote("deleted", "Hidden")])]),
        account("Work", [folder("shared", "Notes", [fakeNote("id3", "Third")])])
    ]});
}
