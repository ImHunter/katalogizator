# Change history

This file records user-visible changes. New entries go under `[Unreleased]`; on
release, `tool/release.ps1` moves them into the version section and updates the
"What's new?" section of the store listing.

## [Unreleased]

## [1.8.0+14] - 2027-01-02

### Added

- Every screen except the main one now has a Home button in the top bar for a
  quick return to the main screen.

### Changed

- The Neighbors screen now shows the name of the anchor whose neighbors are
  listed, right under the title.

### Fixed

- In normal scanning mode, scan confirmation now vibrates with a single 200 ms
  pulse, like "Miss": the short 30 ms tick could be imperceptible.
- In neighbor-definition mode, every scan now gives a single 200 ms pulse, like
  "Miss": the short signals could fail to trigger before.

## [1.7.3+13] - 2027-01-02

### Fixed

- Backup import rejects an oversized or suspicious archive before unpacking,
  protecting memory and storage.

## [1.7.2+12] - 2027-01-02

### Changed

- Search vibration no longer depends on the system "Touch vibration" setting:
  feedback is controlled by the app's "Scan feedback" switch.

## [1.7.1+11] - 2027-01-02

### Changed

- In search mode, repeated scans of the same tag are suppressed for 0.8 seconds
  instead of 1 second.
- Search verdict vibrations are now more distinct: "Cold" and "Miss" get one
  200 ms pulse, "Warm" and "Hot" get two 200 ms pulses with a 300 ms pause, and
  "Bingo" gets one 800 ms pulse.
- Leaving a card during search now turns the mode off and closes the card
  immediately — without asking; the journal is already saved.
- The screen no longer turns off during Bingo search or neighbor detection. The
  search journal and neighbor log are limited in height, scroll, and keep the
  last 20 entries.

## [1.7.0+10] - 2027-01-01

### Added

- During search, a heat indicator with three signal bars appears over the screen
  for 1.5 seconds.

### Changed

- Catalog styling now matches the rest of the app: anchors look like section
  headers, the colored background is gone, and item pictograms have no frame.
- The repeat suppression window for the same tag is reduced to 1 second.
- Search vibration now tells the levels apart: "Cold" and "Miss" each get one
  short pulse, "Warm" and "Hot" get two short pulses, and "Bingo" gets one long
  pulse; a repeated scan no longer cuts off the main signal.
- The top bar of an entity card shows the entity kind again ("Item", "Box",
  "Anchor"); the kind icon remains at the start of the editable name, and the
  name is not duplicated.
- On the Neighbors screen, a neighbor is now added with the floating "+" button
  in the bottom right corner; the separate "Add neighbor" button is gone.
- Leaving the Neighbors screen while defining neighbors now turns the mode off and
  closes the screen immediately — without a stop confirmation; changes are already
  saved.

## [1.6.0+9] - 2027-01-01

### Added

- In normal mode, scanning a known box or anchor tag opens the contents screen: a
  flat list of items with tag filter chips, box and item counters, and an "Open card"
  button. Scanning another known tag replaces the contents on the same screen. The
  item description, if entered, is shown under its name.

### Changed

- In the anchor card the separate "Neighbors" button is removed: the neighbors row
  is now tappable (with a chevron) and opens the neighbors screen on tap.
- The neighbor picker now shows which anchor the neighbor is chosen for: the title
  "Choose neighbor" and a fixed line "Neighbor for anchor "X"" under it.
- The entity card no longer has a title in the top bar: the kind icon now sits at
  the start of the editable name, so the name is shown once.

## [1.5.0+8] - 2026-12-29

### Changed

- In item and box cards, tapping or long-pressing a filled "Box"/"Anchor" field
  opens the linked entity's card; tapping an empty field opens the picker.
- In the box and anchor pickers the current value is shown in bold; "+" creates
  the entity and opens its card immediately, and going back returns to the
  original card with the field filled.

## [1.4.0+7] - 2026-12-28

### Added

- Added interface languages: Ukrainian, Kazakh, Belarusian, German, French and
  Spanish.
- The language picker in Settings is now a dropdown; the app name in the
  launcher is localized, and the latest release notes are translated into all
  interface languages.
- One-tap export to `Documents/antresol` on Android 10+; changing the folder and
  "Save as…" are available in the "Export data" menu.
- A last-export card in Settings: location, size, contents, warnings, and links to
  full results and the export journal.
- From the details of a journal entry you can immediately import that file.
- Import from the last export, another file or recent copies; confirmation with a
  "now / in file" table and an optional safety copy (off by default).
- Settings now has a full catalog clear: entities, tags and database photos are deleted;
  photo files on disk remain.

### Changed

- New files are named `antresol-…`; import accepts only archives with the `.asl`
  marker file. Old copies without it are not imported.
- The journal stores size, URI, tags, NFC tags, duration and versions; records from
  the previous format are read without loss.
- Items have new pictograms: the catalog shows whether an item has photos and a
  description, and the item card uses its own outline pictogram instead of the
  previous icon.
- Settings sections now have pictograms; the "Language" section uses a globe.
- A photo caption is now shown under the main photo and edited right there,
  without a dialog or the long-press menu.
- The delete button in a card now names the entity being deleted: "Delete item",
  "Delete box" or "Delete anchor".
- The unknown NFC tag menu now explains that the tag isn't linked yet and offers to
  pick a type — box or anchor — either creating a new one or linking the tag to an
  existing one.

## [1.3.0+6] - 2026-12-27

### Added

- Settings → About now has a "What's new" item with the version history.

### Changed

- Removed the About item from the main menu; the section now lives only in Settings.

## [1.2.2+5] - 2026-12-27

### Changed

- In Settings, "Import catalog" was renamed to "Import data", with the subtitle
  "Replace the current data from an archive"; import dialogs now say "data" instead
  of "catalog".

## [1.2.1+4] - 2026-12-27

### Changed

- In Settings, "Export catalog" was renamed to "Export data", with the subtitle
  "Save data and photos to an archive".

## [1.2.0+3] - 2026-12-27

### Added

- Backup is saved as an `.asl` file (ZIP inside); import accepts only `.asl` files.
- The "Export results" window shows the saved file name and its location.

### Changed

- Export saves the file through the system "Save as" dialog; the system "Share"
  sheet is no longer opened.
- Cancelling the system save dialog cancels the export.

### Fixed

- Import in "database" mode does not re-encode WebP up to 1024 px; if compression
  fails, the original bytes are kept.

## [1.1.0+2] - 2026-12-23

### Added

- Undo: a snackbar after deletion and quick relinking.
- Search by item description, box and anchor names, and tags.
- Manual neighbour status and creating an anchor from an unknown tag.
- NFC tag in anchor and box cards: display, set, move, and choose.
- Description is edited directly in the card; the entity kind is shown in the
  header.
- Privacy policy, release signing, and a new `applicationId`.

## [1.0.0+1] - 2026-12-19

### Added

- First release: the "anchor → box → item" catalog, NFC tags, photos, tags,
  search, ZIP backup, and light and dark themes.
