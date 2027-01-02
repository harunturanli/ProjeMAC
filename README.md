<div align="center">

**English** | [Türkçe](README.tr.md)

<img src="docs/assets/logo.png" alt="ProjeMAC Logo" width="160" />

# ProjeMAC

**A 100% local (zero-cloud / offline-first), ultra-fast Microsoft Project alternative for macOS.**

Built with Swift 6 + SwiftUI + AppKit (`NSTableView` & `CoreGraphics`) + SQLite (`GRDB.swift`). Every project is kept in a single portable `.mproj` file.

[![macOS](https://img.shields.io/badge/macOS-14.0%2B-000000?logo=apple&logoColor=white)](https://github.com/harunturanli/projemac/releases)
[![Apple Silicon and Intel](https://img.shields.io/badge/Mac-Apple%20Silicon%20%7C%20Intel-2563eb)](https://github.com/harunturanli/projemac/releases/latest)
[![Release](https://img.shields.io/github/v/release/harunturanli/projemac?label=Release&color=2563eb)](https://github.com/harunturanli/projemac/releases/latest)
[![Swift](https://img.shields.io/badge/Swift-6.0-F05138?logo=swift&logoColor=white)](https://swift.org)
[![Downloads](https://img.shields.io/github/downloads/harunturanli/projemac/total?color=16a34a&logo=github&label=Downloads)](https://github.com/harunturanli/projemac/releases)
[![Size](https://img.shields.io/badge/DMG-~11%20MB-16a34a)](https://github.com/harunturanli/projemac/releases/latest)
[![License: PolyForm Noncommercial 1.0.0](https://img.shields.io/badge/License-PolyForm%20Noncommercial%201.0.0-blue.svg)](LICENSE)

### [⬇️ Download the Latest ProjeMAC (.dmg) — Apple Silicon & Intel](https://github.com/harunturanli/projemac/releases/latest/download/ProjeMAC_aarch64.dmg)

[Release notes (Turkish)](CHANGELOG.md)

</div>

---

## About

ProjeMAC is a native app for preparing and tracking project plans on your Mac. The task table, Gantt chart, resources, costs, baseline comparison and Dashboard all belong to the same project. You need no account and no server, and you can exchange plans with MS Project through XML.

## Screenshots

The screenshots show the Turkish interface; the app is also available in English, German and French.

<div align="center">
  <img src="docs/assets/screenshot-dashboard.png" alt="ProjeMAC Dashboard" width="880" />
  <p><em>Dashboard — progress, finish date, cost, late work, progress curve and milestones on one page (sample project)</em></p>
</div>

<div align="center">
  <img src="docs/assets/screenshot-gantt-dark.png" alt="ProjeMAC Dark Mode WBS & Gantt" width="880" />
  <p><em>Dark mode — Task tab: WBS table, Gantt chart and task panel (sample project)</em></p>
</div>

<div align="center">
  <img src="docs/assets/screenshot-tracking-light.png" alt="ProjeMAC Light Mode Tracking Gantt" width="880" />
  <p><em>Light mode — View tab: Tracking Gantt with gray baseline bars and variances in days; task panel closed (sample project)</em></p>
</div>

<div align="center">
  <img src="docs/assets/screenshot-resources.png" alt="ProjeMAC Resource Sheet" width="880" />
  <p><em>Resource Sheet — editing in the row, overload and leave warnings (sample project)</em></p>
</div>

<div align="center">
  <img src="docs/assets/screenshot-calendar.png" alt="ProjeMAC Working Calendar" width="620" />
  <p><em>Working Calendar — working hours and breaks day by day; holidays are on the second tab</em></p>
</div>

<div align="center">
  <img src="docs/assets/screenshot-customer.png" alt="ProjeMAC Customer Output" width="880" />
  <p><em>Customer Output — PNG without costs, with logo and company name (company and customer are fictitious)</em></p>
</div>

<div align="center">
  <img src="docs/assets/screenshot-customer-summary.png" alt="ProjeMAC Customer Status Summary" width="520" />
  <p><em>Customer Status Summary — the Dashboard on a single page without costs, with logo (company and customer are fictitious)</em></p>
</div>

---

## Key Features

### ⚡ High-Performance CPM Scheduling Engine (`Actor`)
- Recalculates **projects with 2,000+ tasks in < 60 ms** (release benchmark: ~58 ms).
- **Forward pass (`ES`, `EF`)** and **backward pass (`LS`, `LF`)** on a topological sort (Kahn).
- All 4 dependency types (**`FS`, `SS`, `FF`, `SF`**) with positive **lag** and negative **lead**; links given to summary tasks apply to their subtasks.
- All 8 task constraints (**`ASAP`, `ALAP`, `MSO`, `MFO`, `SNET`, `SNLT`, `FNET`, `FNLT`**) and automatic or manual scheduling.
- **Total slack**, **free slack** and automatic highlighting of the **critical path**.
- **Violation Resolver:** One-click suggestions for circular dependencies (`A → B → C → A`) and for impossible constraints or deadlines.
- **Public and religious holidays of 246 countries (2025–2035):** Search for a country, choose the years, look through the list and add the ones you want. Half days are included, existing entries stay, and dates that are not confirmed yet are left out and named. Works offline.
- **Regional formats per project:** Dates, times, separators, currency, first day of the week and weekend follow the country you choose, independently of the app's language, on screen and in exports. Amounts are never converted.

### 📊 Modern Apple Interface with Familiar Habits
- **Modern Apple Ribbon:** `.ultraThinMaterial` background, SF Symbols and the collapsible tabs *Task*, *Resource*, *Project*, *View*, *Format* and *Dashboard*; **System / Light / Dark** appearance beside the Command Palette.
- **Button Popups:** Resting the pointer on a button shows its name, shortcut and purpose in the chosen language.
- **WBS Table as Fast as Excel (`NSTableView`):** Editing in the cell, instant indent and outdent with `Tab` / `Shift+Tab`, automatic WBS codes (`1`, `1.1`, `1.1.1`) and summary task roll-up.
- **Row Editing:** Multiple selection, cut/copy/paste between projects, collapsing summary tasks, moving by dragging, duplicating with subtasks, a context menu, and typing dates into the Start and Finish cells.
- **Working Calendar:** Working hours and breaks day by day, holidays, half days, extra working days and ready-made holidays by country.
- **Quick Duration & Predecessor Entry:** `5d`, `4h`, `2w`, `0d` (becomes a milestone) and the syntax `2, 3SS+2d, 4FF-1d`.
- **Updates Inside the App:** Checks in the background at every start and shows what is new. Downloading and installing each wait for your approval.
- **Background Operation:** When the last window is closed, the app stays open in the menu bar and the project comes back as you left it.
- **Interactive Gantt & Tracking Gantt:** Drag bars to move dates, drag the right end to change the duration, orthogonal dependency arrows, slack line, gray baseline bar and variance (`+1.0d`).
- **Dashboard:** Actual and expected completion, finish, time remaining, cost, late and critical work, progress curve, phases, resource workload and items that need attention on one page; compares with the baseline if there is one, and a click on a task opens it in the Gantt chart.
- **`⌘K` Command Palette & `⌘I` Inspector:** Commands, views and tasks at Spotlight speed; atomic undo / redo with `⌘Z` / `⌘⇧Z`.

### 💰 Resource Sheet, Costs and File Compatibility
- **Resource Sheet:** Work, material and cost resources edited in the row; several assignments per task by percentage or quantity, personal leave, overload warnings and leveling with one command. Costs roll up to summary tasks (work: `Fixed + Working Hours × Rate + Per Use`; material and cost resources are multiplied by units, not hours).
- **Project Settings:** Project name, start date and currency (TRY, USD, EUR, GBP); automatic tasks are recalculated when the start changes.
- **Portable `.mproj` Format:** Each project file is a complete SQLite (WAL) database; changes are written in a single transaction.
- **Full Backup & Restore:** File > Full Backup puts all projects, logos and settings into one verified file, optionally encrypted with a password (AES-256). Restoring shows the contents first, makes a safety backup and never changes existing projects. Works offline.
- **MS Project XML (`.xml` / MSPDI):** Imports and exports tasks, hierarchy, dependencies, constraints, resources, assignments, the project calendar and personal leave without external dependencies (baselines, task calendars and resource-specific working hours are not transferred).
- **MS Project `.mpp` Bridge (optional):** The `mpxj-bridge` helper does not come with the app; build it from `Tools/mpxj-bridge/` and place it in `ProjeMAC.app/Contents/Helpers/`. Alternative: save the file as `.xml` in MS Project.
- **Customer Output:** PDF, PNG, Excel, CSV and MS Project XML without costs, rates, resources, leave, notes or critical path, from its own menu on the Project tab. The one-page **Status Summary**, the Dashboard without costs, is available as PDF or PNG. The names and logos of your company and the customer appear at the top of PDF, PNG, Excel and printed pages; both logos are stored in the project file.
- **Excel (XLSX), CSV (UTF-8 BOM) & Print-Ready PDF / PNG:** Excel workbook with real dates and numbers, CSV for Excel (columns are recognized by their headers; constraints and manual scheduling included), multi-page vector **PDF** (`A4/A3/Letter`) and a **PNG** Gantt chart with all tasks (2x Retina; 1x for very long projects).

---

## System Requirements

- macOS 14.0 or later
- A Mac with Apple silicon or an Intel processor; the same download runs on both (from the version after 1.3.2)

---

## Installation

1. Download **`ProjeMAC_aarch64.dmg`** from the [Releases page](https://github.com/harunturanli/projemac/releases/latest).
2. Open the DMG and drag **ProjeMAC** to the **Applications** folder.
3. If macOS warns about an *unidentified developer* on first launch, you can run these commands in Terminal:
   ```bash
   xattr -cr /Applications/ProjeMAC.app
   open /Applications/ProjeMAC.app
   ```

## Usage

1. Choose the app language on first launch.
2. Start with **Add Task**, try a ready-made project with **Load Sample Project**, or import an XML or CSV file from the Project tab.
3. Type durations and predecessors into the table; dates and the critical path are calculated for you.
4. Save the project as an `.mproj` file with `⌘S`.

To quit the app completely, use `⌘Q` or **Quit** from its menu bar icon.

### Keyboard Shortcuts

| Shortcut | Action |
| :--- | :--- |
| `⌘K` | Command & Task Palette |
| `⌘1` – `⌘4` | Gantt / Tracking Gantt / Resource Sheet / Dashboard |
| `⌘+` / `⌘-` | Zoom Timescale In / Out |
| `⌘R` | Recalculate |
| `⌘,` / `⇧⌘,` | App Settings / Project Settings |
| `⌘P` | Print |
| `⌘I` | Details Panel (Inspector) |
| `Tab` / `⇧Tab` or `⌘]` / `⌘[` | Indent / Outdent Task |
| `⌘L` | Link to Task Above (FS) |
| `⌘X` / `⌘C` / `⌘V` | Cut / Copy / Paste Tasks |
| `⇧` / `⌘` + click | Select Several Tasks |
| `⌘D` | Duplicate Task with Subtasks |
| `⌃⌘↑` / `⌃⌘↓` | Move Task Up / Down |
| `←` / `→` | Collapse / Expand Summary Task |
| `⌘Z` / `⌘⇧Z` | Undo / Redo |
| `⌘S` | Save the `.mproj` Project |
| `Delete` | Delete Selected Task |

---

## Supported Languages

Turkish, English, German and French. You choose the language on first launch and can change it later with the globe button in the top strip. Screens, messages, PDF, PNG, CSV and Dashboard output use the chosen language, as do dates, numbers, currency and duration units. Names and notes you type into a project are not translated.

---

## Data Storage and Privacy

- Projects are kept only in `.mproj` files, where you choose to save them. The working copy of an open project is kept in the macOS temporary folder.
- Settings such as language, appearance and company details are stored in your user account on this Mac.
- There is no account, cloud sync or usage tracking.
- The app checks GitHub for a new version each time it starts and sends no project data. You can turn this off in ProjeMAC > Settings. Newer holiday data is only fetched when you press Update Data.
- **Help > Report a Bug** and **Make a Suggestion** open a draft in your mail app that contains only the app and macOS versions. Sending it is up to you.

---

## Development

Requirements: **macOS 14.0+**, **Xcode 16+** or **Swift 6.0+**.

```bash
git clone https://github.com/harunturanli/projemac.git
cd projemac
swift test
chmod +x build_app.sh
./build_app.sh
open dist/ProjeMAC.app
```

| Folder | Content |
| :--- | :--- |
| `Core/` | Scheduling, data, file exchange and translations |
| `Sources/ProjeMAC/` | The macOS app and its screens |
| `Tests/` | Tests |
| `Tools/` | Installer package and the optional `.mpp` bridge |

`Tools/installer/build_installer.sh` prepares the installer (a DMG with a PKG). It publishes nothing; the options for signing, notarization and a build for a single processor type are explained at the top of the file. The app language is not chosen during installation but by each user on first launch.

---

## Contributing

1. Open an [issue](https://github.com/harunturanli/projemac/issues) for bugs and suggestions.
2. To contribute code, fork the repository and make your change on a separate branch.
3. Write new user-facing texts in Turkish with `L("…")` and add their translations in all languages to `Core/Localization/Translations.swift`.
4. Run the tests with `swift test` and open a pull request.

---

## License

ProjeMAC is **source-available**: the source code is open to read, and noncommercial use, changes and sharing are allowed under the [PolyForm Noncommercial License 1.0.0](LICENSE).

- **Commercial use requires prior written permission:** [hrn@trnl.net](mailto:hrn@trnl.net)
- Versions 1.2.2 and earlier were published under the [MIT License](docs/licenses/MIT-1.2.2-and-earlier.txt); copies of those versions keep it.
- Third-party components keep their own licenses: [THIRD_PARTY_NOTICES.txt](THIRD_PARTY_NOTICES.txt)

Copyright © 2027 Harun Turanlı / TrnL Software

---

## Contact and Other Projects

- E-mail: [hrn@trnl.net](mailto:hrn@trnl.net)
- Bugs and suggestions: [GitHub Issues](https://github.com/harunturanli/projemac/issues)
- Other projects: [github.com/harunturanli](https://github.com/harunturanli?tab=repositories)
