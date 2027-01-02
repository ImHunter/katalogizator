# Entresol: A Field Diary of a Keeper of Order

[Читать по-русски](user-guide.md)

You are a keeper of order. Somewhere in the wardrobe there are boxes, on the shelves
there are things, and on the dividers there are tags. Your mission: find what you
need in seconds, even if you have not looked into the far corner for a long time.

The game works offline. You only need a phone with NFC, a few tags, and a little
curiosity.

## Who lives in your world

- **Anchor** — a beacon and a "district": a shelf, a compartment, a corner of the
  wardrobe. An anchor's NFC tag is optional, and its neighbors are anchors standing
  nearby.
- **Box** — a chest with an NFC tag. Items go into boxes. A box may have an anchor or
  may not — in that case it lives in the "No anchor" section.
- **Item** — a treasure. Items have no tag; an item is bound to a box **or** an
  anchor (only one of them).
- **NFC tag** — a portal: hold the phone to it and either the contents of a box or
  anchor opens, or the game asks what this tag is.

## A look at the header: the NFC status line

At the very top of every screen, under the title, lives the status line: an NFC
icon, a colored dot, and a label. The dot tells you what the scanner can do:

- 🟢 **green** — the scanner is listening for tags;
- 🟡 **yellow** — scanning is paused: a dialog is open, a menu is open, the screen
  does not work with NFC ("Tags", "Settings"), "Neighbors" without defining, or a
  box/anchor picker is open; as soon as you return to scanning, the hunt continues;
- 🔴 **red** — NFC is unavailable (turned off or not present on the phone). Instead
  of a mode it says **"Unavailable"**.

When the scanner is active, the text next to the dot says what is happening:
**"Scanning"**, **"Bingo"**, **"Defining neighbors"**, or **"Binding"**. One glance
at the header and you know where you are in the game.

## The secret weapon: a long press

The most useful things are hidden under a long press — **press and hold** your
finger. If something is not visible on the screen, first try holding.

- **In the catalog** — long press an anchor, box, or item: "Open card", and for a box
  or anchor also "Open catalog", as well as "Delete".
- **In a card** — long press the large photo or a thumbnail: "Make main", "Replace",
  "Photo caption", "Delete photo".

Deletion always asks for confirmation. Immediately after deleting an entity, photo,
tag, or tag type, a snackbar with **"Undo"** appears at the bottom: press it and
everything returns together with its links. Once the snackbar has disappeared, the
deleted item cannot be restored.

## Level 1. Portal seals

An anchor and a box are not created by a button — they are summoned by scanning an
unknown tag. Hold the phone to the tag, and if the game does not recognize it, the
"Unknown tag" menu appears: **"Box"**, **"Anchor"**, or **"Skip"**. "Skip" leaves the
tag unknown — if you change your mind, hold the phone to it again.

Choosing the kind opens a name dialog. Enter a name and press **"Save"** — the tag is
bound, the card of the new box or anchor opens, and from now on holding the phone to
the tag will open its contents. If you change your mind, press "Cancel": the entity is
not created and the tag becomes unknown again. The name, description, and photos can
be changed later as much as you like.

If a suitable box or anchor has already been created without a tag, in the "New box"
or "New anchor" dialog you can press **"Choose"** — a searchable list of entities of
the same kind without a tag opens. Choose the one you need: the scanned tag will be
bound to it, no new entity is created, and its card opens. Entities that already
have a bound tag are not shown in the list; if there are no free ones, the "Choose"
button is disabled. The button is present only when creating from an unknown tag in
normal mode; it is absent in neighbor defining mode.

In normal mode, a known tag opens the **contents** of its anchor or box — a flat list
of items. The header shows what the entity is and how many boxes and items it has; the
"Open card" button leads to the usual card for editing. Above the list there are only
tag chips: choose one or more to filter the items. A box lists its items; an anchor
lists the items of all its boxes and the items bound directly to the anchor. If the
item has a description, it appears below the name, above the box or anchor line. Under
each item's name, a small line says which box or anchor it belongs to. If there are no
items, the screen says so. Scanning another known tag while the contents are open
replaces the list in place; scanning the same tag changes nothing. Any accepted scan
outside special modes is confirmed by a short vibration tick.

**A tag dislikes fuss.** In search mode, holding the same tag again within 0.8 seconds
is ignored; in other modes the window is one second: there will be no second screen,
no menu opens, the field does not change. But the tag is counted: a short vibration
tick and, if the screen has a journal or log, a "repeat" line. After that you can scan
again.

**Empty containers.** Newly created anchors or boxes with nothing inside are visible
in the catalog as empty rows. This is not a loss: scanning the tag opens empty contents
with an "Open card" button, and a long press in the catalog opens the card. Tapping an
empty box or anchor does not expand anything while there is nothing to show inside.

If NFC is off, the game says so and the scan buttons become unavailable. Turn NFC on
and return to the app — everything comes back to life. The catalog still works
without NFC.

## Level 2. Moving in

A new item is born from the **"+"** button in the catalog. A "New item" dialog opens
with a name field: enter a name and press **"Save"** — the item is created and its
card opens. If you press "+" inside an anchor's or box's catalog, the item is bound
to it immediately. Cancel creates nothing.

The top bar of a card shows the entity kind: "Item", "Box" or "Anchor". The first
row of the card is the kind icon followed by the name, which you can edit by
tapping it; the name is shown once. A long name wraps onto several lines.

An item's card has two rows — **"Box"** and **"Anchor"**. Each has two buttons: an NFC
icon (quick selection by scan) and a magnifying glass (choose from a list). If the row is
filled, tapping or long-pressing its value opens the linked entity's card — a chevron to
the right of the value marks this. Tapping an empty row opens the picker.

**Box.** Press the magnifying glass to open the box picker. If the item already has an
anchor (manually or from its box), the list shows only boxes of that anchor; if there
is no anchor, all boxes are shown. At the bottom of the list there is **"No box"**, and
the **"+"** button creates a new box with the item's current anchor and opens the new
box's card, where you can add a description and photos; going back returns to the item's
card with the box already selected. The current box is shown in bold in the picker; if
there is no box, **"No box"** is in bold. Once you choose a box, it is saved, the manual
anchor is cleared, and the
"Anchor" row shows the box's anchor. If the box has no anchor, the "Anchor" field is
empty. A long press on a box in this picker opens the **"Open card"** menu: there you
can fix the name or set the box's anchor. Going back returns to the picker; even if
the box no longer matches the filter or search after the edit, it stays in the list
until the selection is finished.

**Anchor.** The magnifying glass shows all anchors; there is search by name, a **"No
anchor"** row, and "+" for a new anchor. The current anchor is shown in bold. While the
item has a box, "No anchor" is
disabled. If the box does not yet have an anchor, choosing an anchor in this row
writes it to the box — the item stays in the box. If the box already has another
anchor, choosing a new one clears the box and writes the anchor manually; choosing
the same anchor as the box's changes nothing. "+" creates an anchor and opens its card;
going back returns to the owner's card with the anchor selected. A long press on an
anchor also opens the **"Open card"** menu; going back
returns to the picker.

**By scan.** The NFC icon in the "Box" row turns on quick box selection: hold any box
tag — it is set immediately, even if the box has another anchor. The NFC icon in the
"Anchor" row likewise accepts any anchor. A wrong tag (for example, an anchor in the
box field) shows a message and gives an error vibration, after which you can hold the
right tag. A successful scan is confirmed by a double vibration and turns the mode
off; tapping the active NFC icon again also turns it off. Quick selection has no
journal. If the new binding was a mistake, press **"Undo"** in the snackbar that
appears — the previous box or anchor returns.

**Clear the box or delete it.** If you choose "No box", the box is cleared, and its
anchor stays with the item as a manual anchor. When a box is deleted as an entity, its
anchor also stays with its items. A manual anchor can be removed only when there is no
box anymore: choose "No anchor" in the anchor list.

**About a box.** In its card, the "Anchor" row works the same way: NFC icon, magnifying
glass, and tapping the value opens the anchor's card; the current anchor is shown in
bold in the picker. An anchor can be set, changed, or cleared without NFC. Items in the
box immediately show the box's new anchor.

**Entity tag.** An anchor's or box's card has an NFC tag row. If a tag is bound, its
UID is shown — "Tag: 04:A2:7B:1C"; if not — "No tag set". The **"Set tag"** button
starts waiting: hold a free tag to the phone — it will be written to the entity, and
the previous tag, if any, will be replaced. While waiting, the header says "Setting
tag", the row says "Hold a tag to the phone", and the button is called **"Cancel"**.
If you hold a tag that already belongs to another box or anchor of the same kind, the
game asks **"Move tag?"** and shows both owners' names; if this entity already has a
tag, it warns that it will be removed. "Move" transfers the binding, "Cancel" leaves
everything as it is and continues waiting. A tag of another kind cannot be set: an
anchor tag for a box, a box tag for an anchor; the game will tell you. Tapping the tag
row itself opens **"Choose tag"**: a list of saved tags of the same kind and
**"No tag"**. Choosing "No tag" removes the tag with the possibility to undo; choosing
someone else's tag asks about moving again. After a successful setup, press **"Undo"**
in the snackbar to restore the previous tag. When NFC is off, the "Set tag" button is
disabled.

An item stores one thing: a box **or** a manual anchor. The "Anchor" field while there
is a box shows its anchor. The "Find" hunt for an item needs an anchor — a direct one
or the anchor of its box. If the box has no anchor, search is unavailable.

## Level 3. The hot–cold hunt

Open the card of an item with an anchor and press **"Find"**. The button becomes green
**"Finish search"**, and quick field actions become unavailable: right now you are a
hunter. Hold tags to the phone, and the game tells you how close you are:

- **"Bingo"** — the target is found: the tag of the item's anchor (if the item is bound
  to the anchor) or the tag of its box. One 800 ms pulse. The mode
  ends by itself, but the card does not open — that is by design.
- **"Hot"** — the tag of the anchor of the box containing the item, or another box in
  the same anchor. Two 200 ms pulses with a 300 ms pause.
- **"Warm"** — a neighboring anchor (or a box in it). Two 200 ms pulses with a 300 ms
  pause, same as "Hot".
- **"Cold"** — someone else's anchor or a box in someone else's anchor. One 200 ms
  pulse:
  the tag was read, but it does not bring you closer.
- **"Miss"** — an unknown tag or a box without an anchor. One 200 ms pulse, same as
  "Cold".

"Warm" and "cold" are not a verdict but a hint. Keep searching until "Bingo" triggers.

A repeated scan of the same tag does not interrupt a signal that has already started.

**Hunter's journal.** Every scan during a search leaves a row on the card: a pictogram
of what was scanned, its name (or UID for an unknown tag), the verdict, and the time.
New rows go on top; the last 20 are kept. The journal area is limited in height and
scrolls. While the search is running, the screen stays on. After the search ends, the
journal remains while you are on the card; a new search clears it.

**Heat indicator.** After each scan, a hint appears over the screen for 1.5 seconds:
three signal bars and the verdict word in the verdict color. "Warm" fills one bar,
"Hot" fills two, "Bingo" fills all three; "Cold" and "Miss" have empty bars. The
indicator does not block buttons and does not replace the journal.

You can stop the hunt with the green button. Leaving the card with the system Back
button or arrow during a search ends the search and closes the card immediately —
without asking.

Search vibration is controlled by the **"Scan feedback"** switch in Settings and does
not depend on the system touch vibration setting.

## An unknown tag — four faces

The same unknown tag behaves differently depending on where you hold it:

| Where the tag was scanned | What happens |
|---|---|
| Normal mode | The "Box / Anchor / Skip" menu |
| "Find" hunt | "Miss", an "unknown tag" row in the journal, nothing is created |
| Quick field selection (NFC icon) | A tag of the wrong kind or an unknown tag — a message and waiting; the item does not change |
| Defining neighbors | A log row "unknown tag — (not applicable)", nothing is created |

## Level 4. The neighbor cartographer

Every anchor has a neighborhood. Open an anchor's card and tap the **"Neighbors: N"**
row (with a chevron) — the neighbors list opens. The
neighbors list is marked with symbols: "?" — not marked yet in this session, "✓" —
confirmed by a scan or manually, "+" — added in this session. Tap a symbol to toggle
"?" ↔ "✓" manually; for "+" the first tap sets "✓". This works without NFC too.
Tapping a neighbor opens nothing; a neighbor can be deleted with the trash can — the
game asks for confirmation.

A neighbor can also be added without scanning: press the floating **"+"** button in
the bottom right corner — an anchor picker with search opens, with the title
**"Choose neighbor"** and a fixed line **"Neighbor for anchor "X""** naming the
current anchor. The current anchor and already selected neighbors are not shown in
the list; inside the picker, the **"+"** button creates a new anchor without an NFC
tag. The
chosen anchor immediately becomes a neighbor in both directions and gets "+", but it
does not appear in the scan log. This way anchors without tags can become neighbors
too.

Press **"Start defining neighbors"** — the button becomes green **"Finish defining
neighbors"**, and tags begin to tell who stands where:

- A scan of an anchor that is already in the list sets its mark to "✓" — confirmed.
- A scan of an unknown anchor adds it with "+" in both directions at once: now they
  are neighbors of each other.
- A scan of a box that has an anchor counts as a scan of its anchor. A box without an
  anchor honestly appears in the log as `box "X" — no anchor`.
- A scan of the anchor itself or of its own box — "reading itself (not applicable)";
  an anchor will not become its own neighbor.
- An unknown tag — the app offers **"Create anchor and add as neighbor"** or
  **"Skip"**. The created anchor receives this tag and immediately becomes a neighbor
  in both directions; on skip, "unknown tag — (not applicable)" appears in the log.

In neighbor-definition mode, every event is confirmed by a single 200 ms pulse, like
"Miss": a confirmed neighbor, a new neighbor, a scan of itself and an error. The mark
in the list and the log row show what happened. A repeated tag within the suppression
window gives a short tick and a "repeat" row.

The log appears only after pressing "Start"; new rows go on top. While the mode is
active, the screen stays on. The log area is limited in height and scrolls; the last
20 entries are kept. The green button turns the mode off, but the log and statuses
remain on the screen. A new start clears the log and brings back the questions;
entering the screen again also starts with "?", and manual marks are reset. Leaving
with "Back" during the mode turns it off and closes the screen right away, with no
questions; the added neighbors are already saved.

A box without an anchor in this mode appears in the log as "no anchor" — that is
expected.

## Level 5. The photo album

Anchors, boxes, and items all have a photo block. Above it is the title **"Photos: 3"**
(or **"Photos: (none)"** if there are no photos) and the **"Add photo"** button in the
same row; it asks: **"Camera"** or **"Gallery"**. The counter updates by itself after
adding and deleting. A tap on a thumbnail selects it for the large view, and a long
press on the large photo or a thumbnail opens a menu: **"Make main"**, **"Replace"**,
**"Photo caption"**, **"Delete photo"**. The main photo is the first in the carousel;
"Make main" sends the selected one to the beginning. Deletion asks for confirmation;
immediately afterwards you can press **"Undo"** in the snackbar.

In "Settings → Photos" there are two ways to store photos:

- **"In database"** (the default) — photos are scaled down to 1024 px on the long side
  and re-encoded as WebP; metadata together with GPS coordinates disappear from them
  as well.
- **"In files"** — the image stays as it was. A camera shot is copied to the app's
  private folder, while a photo from the gallery stays in its place.

Changing the mode starts **conversion of all already saved photos**. Progress appears
on the screen, then a report: how many were converted and how many failed. An error on
one photo does not stop the others — it stays as it was. While conversion is running,
the window cannot be closed by the system Back button; wait for the report.

When a photo is moved to files, it gets a name that shows whose it is: the entity kind,
its identifier, the name, and the photo identifier — for example,
`item_item-…_Sneakers_photo-….webp`. Identifiers guarantee uniqueness, so two boxes with
the same name will not be confused. If a file in "In files" mode disappears, a
placeholder appears instead of the photo, and the other photos are not affected.

## Level 6. Catalog, search, and tags

**Catalog** is the "anchor → boxes → items" tree. Empty anchors and boxes are visible
too; tapping an empty row does not expand anything. Boxes without an anchor and items
without a binding are collected in the "No anchor" section, while items bound directly
to an anchor go into the "No box" group under it. During search and tag filtering, only
branches with matching items remain. A tap on an anchor's or box's name collapses and
expands the group; a tap on an item opens its card. An anchor's or box's card can be
opened by a long press on the name (menu); scanning a tag opens its contents, and the
card is one button away in the contents header. An item's tags are visible in the row
below its name. The pictogram to the left of an item's name shows whether the item has
photos and a description: the top of the symbol is highlighted when photos exist, and
the bottom when a description exists.

The **"+"** button in the catalog opens the name dialog and creates an item in the
current context: in the general catalog — without a binding, in an anchor's catalog —
to the anchor, in a box's catalog — to the box.

**Search.** The "Search catalog" field ignores case and treats "ё" and "е" as the same
letter. Write words separated by spaces: the more words match, the higher the item
appears. You can search by an item's name and description, the name of its box or
anchor, and tag names — a match in any of these places counts equally. While searching,
the tree is expanded completely.

**Tag filter.** Below the search field are tag chips. Select one or more: items that
have any of the selected tags are shown. Text search and tags work together. If
nothing is found, the catalog says so.

**Tags.** In the catalog menu (three dots in the upper right corner) open **"Tags"**.
Here you can create a tag type (for example, "Season") with the "+" button. A type has
a color: in its row after the name there is a colored dot; tap the dot to open the
color picker dialog and change it. The pencil changes only the name, and the rows of
types and tags themselves are not colored. Tag rows have no dot — color is chosen only
for a type. Inside a type, add tags ("Winter", "Summer"), rename and delete both types
and tags — deletion asks for confirmation. In an item's card, if tags already exist,
the "Tags" section and the **"Choose tags"** button open a list with checkboxes: only
one tag can be chosen per type. If there are no tags in the system yet, tapping anywhere
in the **"Tags"** block opens the tags screen immediately; on return you are back in the
same card. Once you save tags, they appear on the card and in the catalog, colored in
their type's color; the same color is used for tag filter chips in the catalog. While
the "Tags" screen is open, NFC scans are paused — a random tag will not open a card
over the editing screen.

**About deletion.** Deleting an anchor unbinds boxes and items from it; deleting a box
leaves items without a box but keeps its anchor as a manual anchor; a deleted anchor
also disappears from neighbors. All this happens only after confirmation; immediately
after deletion you can press **"Undo"** in the snackbar, and the entity returns together
with its links.

## Level 7. Settings and behind the scenes

The **⋮** menu in the catalog leads to "Tags" and "Settings".

In settings:

- **Language** — System language or one of eight languages (Russian, English,
  Ukrainian, Kazakh, Belarusian, German, French, Spanish); names are shown in their
  own language, and the choice is a dropdown.
- **Appearance** — System, Light, or Dark.
- **Scan feedback** — vibration when reading tags; it can be turned off, while visual
  cues remain. Feedback does not depend on the system touch vibration setting: this
  switch is the only way to turn it off.
- **Photos** — the same "In database / In files" choice with conversion.
- **Backup** — "Export data" builds an `.asl` file (it is a ZIP inside) with a marker
  file and saves it to `Documents/antresol` on Android 10+; on Android 7–9 choose the
  folder once via the system picker. Settings shows the last export card with date,
  file, location, size, contents and warnings; it opens full results and the export
  journal. From a journal entry's details you can import that file. The "Export data"
  menu lets you change the folder, reset it to
  `Documents/antresol`, open "Save as…" or the journal. "Import data" offers the last
  export, another file (opens the `Documents/antresol` folder) or a recent copy; a
  safety copy can be enabled before replacement and is off by default. An archive
  without the marker file is not accepted, including old copies. `.asl` files are not
  encrypted. "Clear catalog" deletes all entities, tags and database photos; photo
  files on disk remain.
- **About** — name, version, "What's new", licenses, and privacy policy; the section
  is available only from Settings.

The catalog, photos, and settings live only on this phone; they do not need the
internet. **Secret move "Relocation":** if Android offers to move the app to a memory
card in the app settings (Settings → Apps → Entresol → Storage → "Change"), after the
next launch the game moves the catalog and photos to the card itself. Move the app
back — the data returns. If there is no such item, the firmware cannot move this app,
and it lives peacefully in internal storage.

## Achievements

| Icon | Title | How to earn |
|---|---|---|
| 🏁 | First step | Create your first item |
| 🗿 | Portal seal | Create an anchor by scanning a tag |
| 📦 | Keeper of boxes | Create a box by scanning a tag |
| 🔗 | Move | Bind an item by scanning |
| 🧭 | Cartographer | Add a neighbor in defining mode |
| 🌡️ | Warm | Get a "Warm" verdict in search |
| ❄️ | Cold | Get "Cold" in search |
| 🎯 | Bingo | Find an item in "Find" mode |
| 🖐️ | Secret agent | Open the menu with a long press |
| 🕵️ | Master of disguise | Hold an unknown tag during search and get "Miss" |
| 📸 | Photo archivist | Add the first photo |
| 🎞️ | Keeper of the archive | Change the photo storage mode and survive the conversion |
| 🏷️ | Librarian | Create a tag type or a tag |
| 🔍 | Sleuth | Find an item through the search field |

## The unfinished scroll

An honest list of what this version does not have yet or what works only partially:

- **Quick NFC selection does not create entities from an unknown tag.** An unknown tag
  is ignored with a message; a new box or anchor can be created with the magnifying
  glass in the field row.
- **There are no automatic backups.** The archive is created manually in settings;
  without it, data lives only on the phone and will disappear if the app is deleted or
  its data is cleared.
- **"Find" is unavailable without an anchor.** This is not a bug: the game has nowhere
  to search from.
- **NFC is required for scanning.** On a phone without NFC or with NFC off, scan buttons
  are unavailable, but the catalog, text/tag search, and photos work.
- **Boxes without an anchor** give "Miss" in search, and a "no anchor" line in defining
  neighbors. This is by design.
