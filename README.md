# App Meter

[![CI](https://github.com/TadelUnso/app-meter/actions/workflows/ci.yml/badge.svg)](https://github.com/TadelUnso/app-meter/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Ko-fi](https://img.shields.io/badge/Ko--fi-Support-FF5E5B?logo=ko-fi&logoColor=white)](https://ko-fi.com/tadel_unso)

**App Meter** is a macOS desktop widget for app developers: the lifetime install
count of every app you publish, and how much it grew today — App Store and
Google Play side by side, right on your desktop. Native Swift + SwiftUI, shown
as a real macOS WidgetKit widget fed by a small menu bar app.

<img src="assets/widget.png" width="377" alt="The App Meter widget on the desktop">

Figures come from your own developer accounts. Neither store publishes exact
install counts publicly, so App Meter cannot work from a store link: it reads
the reports Apple and Google produce for you, using credentials you supply.

## Features

- **Lifetime installs per app** — Apple's total is the sum of the whole
  reporting plan: yearly reports where they exist, falling back to monthly and
  then daily ones for the stretch not yet covered by a closed year or month.
  Apple counts first-time downloads only (updates and redownloads excluded),
  and a closed period is cached locally and never re-fetched. Google's total is
  summed from every monthly Play statistics export, since the export's own
  running total has read zero since a July 2026 format change
- **Today's growth** — the most recent day each store has reported, shown as a
  delta: beside the total in the grid and rows layouts, under a rule below it
  when a single app fills the panel
- **Adaptive layout** — one app fills the panel, two to four share a grid, five
  or more collapse into rows. A written label tells the stores apart: "APP
  STORE" or "GOOGLE PLAY", each in its own colour
- **Freshness footer** — how long ago the figures were last refreshed ("just
  now", "25 min ago"), so a stale panel is never mistaken for a current one
- **Combined total** — when the panel is showing a single app that is on both
  stores, a line under the figures adds their totals and today's growth together
- Either store works on its own — configure only the one you publish to
- Errors ride under the figures, never in place of them: one store failing does
  not blank the other's numbers
- A native desktop widget in three sizes: small and medium hold three apps,
  large holds six; any more are counted in a "+N more" line
- Click the widget to open the app's menu (Settings, updates, Quit) — the
  way in when macOS hides the menu bar icon
- The app fetches and the widget only draws: after the app quits the widget
  keeps the last figures and its "N min ago" line keeps counting
- Launch at login toggle; no Dock icon

## Requirements

- macOS 14+
- Swift 6 toolchain — Command Line Tools are enough (`xcode-select --install`),
  full Xcode is not required
- An App Store Connect account with the Admin, Account Holder or Finance role,
  for the Apple half
- A Google Play developer account, for the Android half

## Install

### From source

```bash
make app
open "dist/App Meter.app"   # or move it to /Applications
```

Then add the widget: right-click an empty spot on the desktop, choose **Edit
Widgets…**, search for **App Meter** and drag the size you want onto
the desktop. Keep the app running — it fetches the figures the widget shows.

## Setup

Open **Settings…** from the menu bar icon (or press ⌘,) and fill in the fields
below. The two key files are copied into your login Keychain; everything else is
a normal preference.

### App Store Connect

You need four things: an issuer ID, a key ID, a vendor number and a `.p8`
private key.

1. Go to [Users and Access → Integrations → App Store Connect API](https://appstoreconnect.apple.com/access/integrations/api).
2. **Issuer ID** is the UUID near the top of the page, with a *Copy* link beside
   it. It is shared by every key on the team.
3. Press **+** next to the *Active* table to generate a key. Name it anything;
   give it **Sales and Reports** access, or **Finance** if that is the closest
   your account offers. Reports on installs are all App Meter reads — no key
   with write access is needed.
4. The new row shows its **Key ID** — ten characters, the same ones that appear
   in the downloaded filename, `AuthKey_<keyID>.p8`.
5. Download the key from that row. **App Store Connect serves the `.p8` once.**
   If it is lost the key can only be revoked and replaced.
6. The **vendor number** lives elsewhere: **Business → Payments and Financial
   Reports**, top left, beside the team name. Digits only.

If you already have a key with Sales and Reports or Finance access *and* still
have its `.p8`, reuse it — there is no reason to generate a second one.

### Google Play

You need two things: a service account key, and the bucket your reports are
exported to.

1. In the [Google Cloud console](https://console.cloud.google.com), under
   **IAM & Admin → Service Accounts**, create a service account. Grant it no
   roles in Cloud — its access comes from Play, in step 3.
2. Open the account, go to **Keys → Add key → Create new key**, and choose
   **JSON**. That downloaded file is what App Meter asks for.
3. In the [Play Console](https://play.google.com/console), go to **Users and
   permissions → Invite new user**, enter the service account's address
   (`…@….iam.gserviceaccount.com`) and grant **View app information and download
   bulk reports (read-only)**. Without this the key exists but reaches nothing.
   Access can take up to 24 hours to propagate after the invite.
4. For the bucket, go to **Download reports → Statistics** and press **Copy
   Cloud Storage URI** beside the *Installs* heading. What lands on the
   clipboard is the bucket with a path attached —
   `gs://pubsite_prod_<account id>/stats/installs/`, or `pubsite_prod_rev_…` on
   older accounts. Paste it exactly as copied; the prefix and the path are
   stripped for you.
5. Also enable the **Cloud Storage API** for your project, under
   **APIs & Services → Library** — without it every read is refused regardless
   of permissions.

### Where the credentials end up

The `.p8` and the service account JSON go into the login Keychain, under the
service `com.sbezbabnykh.app-meter`. Once they are in, the copies you downloaded
can be filed away with the rest of your secrets and removed from disk.

The non-secret half — issuer id, key id, vendor number, bucket, refresh
interval — is stored as ordinary preferences in
`~/Library/Preferences/com.sbezbabnykh.app-meter.plist`. Apple's report history
cache lives in `~/Library/Application Support/App Meter/`. Deleting that file
makes App Meter rebuild its history from scratch on the next refresh — worth
doing if a day's figures look wrong and stay wrong, since a day that settled
with no report cached is never re-checked on its own.

## Freshness

Both stores publish reports on their own schedule: Apple's daily reports land
about a day behind, and Google's can trail by several days. The panel is never
fresher than the store report, and says which day its figures cover. Polling
faster than hourly mostly spends request quota re-reading the same figures.

## Update

The widget keeps itself up to date via
[Sparkle](https://sparkle-project.org): it checks in the background and, when a
new signed release is available, offers to install it in place. You can also
check on demand from the menu bar icon → **Check for Updates…**.

## Uninstall

1. Toggle off **Launch at login** in the menu bar (if you enabled it), quit
   the app, and remove the widget from the desktop (right-click it → **Remove
   Widget**)
2. Remove **App Meter.app** from wherever you put it
3. Optional cleanup — settings, report cache and Keychain items:

```bash
defaults delete com.sbezbabnykh.app-meter
rm -rf ~/Library/Application\ Support/App\ Meter
rm -rf ~/Library/Group\ Containers/857G9GD9Z3.com.sbezbabnykh.app-meter
```

The two credentials stay in the login Keychain until you delete them in
Keychain Access (search for `com.sbezbabnykh.app-meter`), or remove them from
the widget's Settings before uninstalling.

## Feedback

Found a bug or have an idea? [Open an issue](https://github.com/TadelUnso/app-meter/issues) —
bug reports and feature requests are both welcome. The widget's menu bar icon
also has a **Report an Issue** shortcut.

## Development

```bash
make run    # run a dev build
make test   # run the test suite
```

> **Important:** run tests only via `make test`. On a machine without full Xcode
> a bare `swift test` silently runs zero tests and exits 0 — the Makefile passes
> the toolchain flags required for Swift Testing from Command Line Tools.

`make app` signs the bundle with your **Apple Development** identity: macOS will
not load a widget from an ad-hoc signed bundle. Use `make app SIGN="…"` for
another identity; `SIGN=-` (what CI does) still builds, but the widget will not
appear. Either way the bundle is not enough to hand to anyone else — Gatekeeper
wants a Developer ID and a notarisation ticket, which only the release workflow
produces.

SwiftPM has no app-extension product, so the widget is an executable target
(`AppMeterWidgetExtension`, linked with `-e _NSExtensionMain`) that `make app`
and the release workflow wrap into `Contents/PlugIns/AppMeterWidgetExtension.appex`.

## Release

Pushing a `v*` tag runs `.github/workflows/release.yml`: build, Developer ID
signing, DMG, notarisation, Sparkle signature, appcast, GitHub release.

One-time setup, all of it outside this repository:

1. Generate the Sparkle key pair with the framework's `generate_keys`. The
   private half stays in your login Keychain and must never be committed; put a
   base64 copy in the `SPARKLE_PRIVATE_KEY` repository secret, and the public
   half in `Resources/Info.plist` as `SUPublicEDKey`.
2. Add the remaining repository secrets: `MACOS_CERTIFICATE` (Developer ID
   Application `.p12`, base64), `MACOS_CERTIFICATE_PWD`, `APPLE_TEAM_ID`,
   `APPLE_ID`, `APPLE_APP_PASSWORD` (an app-specific password, not the Apple ID
   password).

Then, per release:

1. Bump all three version fields together — `CoreInfo.version`, and the plist's
   `CFBundleShortVersionString` and `CFBundleVersion`. The first two are the
   same string; `CFBundleVersion` is the integer Sparkle compares, so it has to
   grow every time or installed copies will never be offered the update.
2. Commit, then `git tag v0.2.0 && git push origin v0.2.0`.

The workflow's preflight refuses the release if the three version fields
disagree with each other or with the tag, if `SUPublicEDKey` is missing, or if
`CFBundleVersion` did not move past the one already in `appcast.xml`. Each of
those ships a release that looks fine and quietly updates nobody.

## Architecture

```
Sources/AppMeterCore/        — library
  Credentials/               — Keychain storage, credential shape checks
  Stores/                    — the data layer
    AppStoreConnectToken     —   ES256 JWT (CryptoKit, no dependencies)
    AppStoreConnectClient    —   sales reports API, gzip, TSV parsing
    SalesPeriod              —   yearly/monthly/daily plan for the lifetime sum
    InstallHistory           —   closed periods cached forever on disk
    GoogleServiceAccountToken —  RS256 JWT (Security.framework)
    GooglePlayClient         —   Cloud Storage reads, UTF-16 CSV parsing
  Views/                     — the panel: adaptive layout, settings window
  FiguresModel               — polling, per-store failure isolation
  WidgetSnapshot             — what the app hands the widget, via the App Group
Sources/AppMeter/            — app shell: menu bar, Sparkle, widget sync
Sources/AppMeterWidgetExtension/ — the WidgetKit extension: reads the snapshot,
                               never the network or the Keychain
Tests/AppMeterCoreTests/     — the test suite
```

Zero third-party dependencies beyond [Sparkle](https://sparkle-project.org)
for updates: JWT signing, gzip, DER parsing and CSV are all done with what
ships in macOS.

## License

[MIT](LICENSE)
