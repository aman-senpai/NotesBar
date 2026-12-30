# NotesBar release verification

The candidate uses version 1.0.1 build 2 because the published v0.6.1 app already reports 1.0 build 1. Keep the current download links until a new release is available.

## Local verification

```sh
scripts/test.sh
scripts/test-preview.sh
scripts/build.sh CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=-
```

The tests use synthetic Notes records and a disposable Markdown file. The preview test uses a temporary WebKit app and bundled Mermaid 10.9.5 and KaTeX 0.16.22 assets, including fonts. The original licenses ship alongside the assets. External images and links in notes can still require a connection.

## Distribution

Set DEVELOPER_ID to the full Developer ID Application signing identity and NOTARY_PROFILE to a configured notarytool keychain profile. Run `scripts/distribute.sh v1.0.1` only when ready to submit the app to Apple. The script checks the build and signatures, requests notarization, staples the ticket, validates the extracted ZIP and writes its SHA-256 digest. It does not publish to GitHub.

Use a clean account and disposable notes on macOS 15.3 and supported newer releases. Check Automation permission allow, deny and retry, no accounts, two accounts with matching folder names, localized deleted folders, note preview, opening and creation. Confirm the previous release upgrades without losing bookmarks. Check Control + N, Escape, Spotlight opt-in, vault switching, access revocation, offline previews, editing and conflicts with external edits. Confirm the published ZIP matches the cask and website before promotion.
