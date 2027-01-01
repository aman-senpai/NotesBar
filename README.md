<div align="center">
<img src="site/icon.png" alt="" width="92">

# NotesBar — Obsidian menu bar app for Mac

**One Mac menu bar app for both libraries. Press Control + N to find a note, preview Markdown or keep a reference in view.**

[Website](https://aman-senpai.github.io/NotesBar/) · [Download](https://aman-senpai.github.io/NotesBar/#install) · [Release notes](https://github.com/aman-senpai/NotesBar/releases) · [Report a problem](https://github.com/aman-senpai/NotesBar/issues)

![Search and preview in NotesBar](assets/demo.gif)
</div>

[Obsidian menubar setup on Mac](https://aman-senpai.github.io/NotesBar/obsidian-menubar/) · [Search Apple Notes and Obsidian together](https://aman-senpai.github.io/NotesBar/apple-notes-obsidian-search/)

## Quick start

**macOS 15.3+** · [Download ZIP](https://github.com/aman-senpai/NotesBar/releases/download/v1.0.1/v1.0.1.zip)

NotesBar 1.0.1 is ad hoc signed and has not been notarized by Apple. macOS may block the first launch. Install the same release with Homebrew using the command below.

```sh
brew install --cask aman-senpai/apps/notesbar
```

Move the unzipped app to Applications if you installed manually. Choose your Obsidian vault and grant access to Apple Notes when prompted.

## Try it

1. Enable **Global Search Shortcut** in Settings and press **Control + N** from another app.
2. Select a result to preview Markdown, Mermaid diagrams or KaTeX math.
3. Pin a note in a floating window for reference. Press **Escape** to dismiss search.

### Apple Notes results missing?

Check **System Settings → Privacy & Security → Automation** for NotesBar. Some users have reported missing permissions or empty results on macOS, including Tahoe. See [issue #5](https://github.com/aman-senpai/NotesBar/issues/5) for details.

If NotesBar helps you, [star the project](https://github.com/aman-senpai/NotesBar) or [tell us what could work better](https://github.com/aman-senpai/NotesBar/issues).

## 🏗 Architecture

The diagram below outlines the core components and data flow within the application.

```mermaid
graph TD
    A[Global Search Controller] --> B[Vault Provider]
    B --> C[Obsidian Vaults]
    B --> D[Apple Notes Service]
    A --> E[Spotlight Indexer]
    A --> F[Dual-Pane Search View]
    F --> G[Markdown Preview Engine]
    G --> H[Mermaid/KaTeX Rendering]
    F --> I[Floating Window Manager]
```

---

## 🔄 User Workflow

NotesBar streamlines the discovery and interaction of your notes through a unified search-first model.

```mermaid
graph LR
    Start([Global Shortcut]) --> Search[System-Wide Search]
    Search --> Preview[Live Metadata Preview]
    Preview --> Action{Navigation}
    Action --> Floating[Floating Note Window]
    Action --> Native[Native App Handover]
    Action --> Spotlight[Spotlight Tab Search]
```

---

## 🙏 Acknowledgments

* Obsidian ecosystem and URI schemes
* Apple Notes framework and automation services
* Mermaid.js for diagram rendering
* KaTeX for mathematical notation support

## License

[MIT](LICENSE)

## Building from source

See [release verification](RELEASE.md) for the build and regression tests. NotesBar 1.0.1 bundles the assets for offline math and diagram rendering.
