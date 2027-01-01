# NotesBar release verification

[NotesBar v1.0.1](https://github.com/aman-senpai/NotesBar/releases/tag/v1.0.1) is the published Mac release (build 2). The ZIP and Homebrew cask ship the same universal app for macOS 15.3 or later. The app is ad hoc signed and has not been notarized by Apple. macOS may block the first launch.

## Local verification

```sh
scripts/test.sh
scripts/test-preview.sh
scripts/build.sh CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=-
```

The tests use synthetic Notes records and a disposable Markdown file. The preview test uses a temporary WebKit app and bundled Mermaid 10.9.5 and KaTeX 0.16.22 assets, including fonts. The original licenses ship alongside the assets. External images and links in notes can still require a connection.

## Preparing a future notarized release

Set DEVELOPER_ID to the full Developer ID Application signing identity and NOTARY_PROFILE to a configured notarytool keychain profile. Set `TAG` to the new version tag matching the app bundle. Run `scripts/distribute.sh "$TAG"` only when ready to submit the app to Apple. The script checks the build and signatures, requests notarization, staples the ticket, validates the extracted ZIP and writes its SHA-256 digest. It does not publish to GitHub.

Use a clean account and disposable notes on macOS 15.3 and supported newer releases. Check Automation permission allow, deny and retry, no accounts, two accounts with matching folder names, localized deleted folders, note preview, opening and creation. Confirm the previous release upgrades without losing bookmarks. Check Control + N, Escape, Spotlight opt-in, vault switching, access revocation, offline previews, editing and conflicts with external edits. Confirm the published ZIP matches the cask and website before promotion.
