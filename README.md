# mac-chrome-freeze

**English** | [한국어](README.ko.md)

Freeze Google Chrome at v150 on **OpenCore Legacy Patcher (OCLP)** Macs running macOS 12 (Monterey) or macOS 13 (Ventura), blocking automatic updates, update prompts, and unsupported-OS banners.

Designed for legacy Macs using OCLP:
- **macOS 12**: Suppress the end-of-support banner on Chrome 150.
- **macOS 13**: Stay on Chrome 150 to avoid GPU and rendering glitches on OCLP-patched graphics in newer Chrome builds.

> **Security notice**: Disabling browser updates stops security patches. Use only on legacy macOS setups where compatibility is required.

---

## Official Chrome 150 Download

Download directly from Google's official CDN (`dl.google.com`):

```text
https://dl.google.com/dl/chrome/mac/legacy12/GGRO/googlechrome.dmg
```

> **Note**: Download the DMG **before** running `apply`, as `apply` blocks `dl.google.com` in `/etc/hosts`.

---

## Quick Start

```bash
chmod +x chrome-freeze.sh
```

### 1. Remove existing Chrome & updater artifacts

Profiles from newer Chrome versions fail to open on Chrome 150. Back up any local-only bookmarks or passwords via Chrome Sync or export before running `clean`.

```bash
./chrome-freeze.sh clean
```

### 2. Install Chrome 150

Open `googlechrome.dmg` and drag `Google Chrome.app` to `/Applications`.

> **Warning**: **Do not launch Chrome yet.** Launching it once immediately registers `GoogleUpdater` in the background.

### 3. Apply multi-layer freeze

```bash
./chrome-freeze.sh apply
```

What `apply` automates:
1. Locks user and system updater paths as `0`-byte immutable files (`chmod 000`, `chflags uchg`/`schg`).
2. Backs up `/etc/hosts` and blocks IPv4/IPv6 routes for Google update and CDN domains.
3. Creates `/Applications/Chrome Fixed.app` to launch Chrome with `--disable-features=OutdatedBuildDetector` without breaking Chrome's code signature.
4. Generates `~/Desktop/DisableChromeUpdate.mobileconfig` and opens System Settings.

### 4. Finish manual steps

1. In System Settings → **Privacy & Security** → **Profiles**, install **Block Chrome Auto Update**.
2. Launch Chrome using `/Applications/Chrome Fixed.app`.

---

## About the "Managed by your organization" Notice

The `.mobileconfig` profile sets four local policy keys:

- `UpdateDefault = 3` — Disables automatic and manual updates.
- `TargetVersionPrefix = "150."` — Pins Chrome to the 150 branch.
- `SuppressUnsupportedOSWarning = true` — Hides unsupported OS banners.
- `ComponentUpdatesEnabled = false` — Disables non-critical component updates.

Chrome displays *"Managed by your organization"* whenever any enterprise policy is present. It is strictly local and can be inspected at `chrome://policy`. If you remove the profile, updater locks and `/etc/hosts` rules remain active, though OS deprecation banners may reappear.

---

## Status & Rollback

Check current protection status:

```bash
./chrome-freeze.sh status
```

Revert all changes:

```bash
./chrome-freeze.sh restore
```

Then remove **Block Chrome Auto Update** from System Settings → **Privacy & Security** → **Profiles**.

---

## License & Legal Notice

- **License**: Released under the [MIT License](LICENSE).
- **Trademarks**: *Google* and *Google Chrome* are trademarks of Google LLC. *macOS* is a trademark of Apple Inc.
- **Affiliation**: This project is an independent utility and is not affiliated with, endorsed by, or sponsored by Google LLC or Apple Inc.
- **Warranty**: Provided "AS IS" without warranty of any kind.
