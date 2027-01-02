# Änderungsverlauf

Diese Datei dokumentiert die für Nutzer sichtbaren Änderungen. Neue Einträge stehen
unter `[Unreleased]`; bei der Veröffentlichung verschiebt `tool/release.ps1` sie in den
Versionsabschnitt und aktualisiert den Abschnitt „Was ist neu?“ im Store-Eintrag.

## [Unreleased]

## [1.8.0+14] - 2027-01-02

### Hinzugefügt

- Auf allen Bildschirmen außer der Hauptseite gibt es jetzt oben eine
  Schaltfläche mit Haus-Symbol für die schnelle Rückkehr zur Hauptseite.

### Geändert

- Auf dem Bildschirm „Nachbarn“ wird unter der Überschrift jetzt der Name des
  Ankers angezeigt, dessen Nachbarn aufgelistet sind.

### Behoben

- Im normalen Scan-Modus wird die Scan-Bestätigung jetzt mit einem einzelnen
  200-ms-Impuls wie „Daneben“ bestätigt: Der kurze 30-ms-Tipp war
  möglicherweise nicht spürbar.
- Im Modus „Nachbarn bestimmen“ bestätigt jetzt jeder Scan mit einem einzelnen
  200-ms-Impuls wie „Daneben“: Die kurzen Signale konnten zuvor ausbleiben.

## [1.7.3+13] - 2027-01-02

### Behoben

- Der Import einer Sicherung weist ein zu großes oder verdächtiges Archiv schon
  vor dem Entpacken ab und schützt so Speicher und Datenträger.

## [1.7.2+12] - 2027-01-02

### Geändert

- Die Suchvibration hängt nicht mehr von der Systemeinstellung „Vibration bei
  Berührung“ ab: Die Rückmeldung wird über den App-Schalter „Scan-Feedback“
  gesteuert.

## [1.7.1+11] - 2027-01-02

### Geändert

- Im Suchmodus wird ein wiederholter Scan desselben Tags jetzt 0,8 Sekunden lang
  statt 1 Sekunde unterdrückt.
- Die Suchvibrationen sind jetzt deutlicher: „Kalt“ und „Daneben“ — ein
  200-ms-Impuls, „Warm“ und „Heiß“ — zwei 200-ms-Impulse mit 300 ms Pause,
  „Bingo“ — ein 800-ms-Impuls.
- Das Verlassen der Karte während der Suche schaltet den Modus jetzt sofort aus
  und schließt den Bildschirm — ohne Rückfrage; das Journal ist bereits gespeichert.
- Bei der Suche „Bingo“ und der Nachbarn-Erkennung schaltet sich das Display nicht
  mehr aus. Suchjournal und Nachbarprotokoll sind höhenbegrenzt, scrollbar und
  behalten die letzten 20 Einträge.

## [1.7.0+10] - 2027-01-01

### Hinzugefügt

- Im Suchmodus erscheint für 1,5 Sekunden ein Wärmeindikator (drei Signalbalken)
  über dem Bildschirm.

### Geändert

- Die Katalogdarstellung entspricht jetzt dem übrigen App-Stil: Anker sehen wie
  Abschnittsüberschriften aus, die farbige Hinterlegung ist entfernt und die
  Gegenstands-Piktogramme haben keinen Rahmen mehr.
- Das Wiederholungsfenster für dasselbe Tag wurde auf 1 Sekunde verkürzt.
- Die Suchvibration unterscheidet jetzt die Stufen: „Kalt“ und „Daneben“ — ein
  kurzer Impuls, „Warm“ und „Heiß“ — zwei kurze, „Bingo“ — ein langer; ein
  wiederholter Scan unterbricht das Hauptsignal nicht mehr.
- In der oberen Leiste der Entitätskarte wird wieder die Art der Entität
  angezeigt („Gegenstand“, „Box“, „Anker“); das Typ-Symbol bleibt am Anfang des
  editierbaren Namens, der Name wird nicht doppelt angezeigt.
- Auf dem Bildschirm „Nachbarn“ wird ein Nachbar jetzt mit der schwebenden
  „+“-Schaltfläche unten rechts hinzugefügt; die separate Schaltfläche „Nachbarn
  hinzufügen“ gibt es nicht mehr.
- Das Verlassen des Bildschirms „Nachbarn“ während der Nachbarn-Erkennung schaltet
  den Modus jetzt sofort aus und schließt den Bildschirm — ohne Rückfrage; die
  Änderungen sind bereits gespeichert.

## [1.6.0+9] - 2027-01-01

### Hinzugefügt

- Im normalen Modus öffnet das Scannen eines bekannten Box- oder Anker-Tags jetzt
  den Bildschirm „Inhalt“: eine flache Gegenstandsliste mit Tag-Filtern, Zählern für
  Boxen und Gegenstände und der Schaltfläche „Karte öffnen“. Das Scannen eines anderen
  bekannten Tags ersetzt den Inhalt auf demselben Bildschirm. Die Beschreibung des
  Gegenstands wird unter seinem Namen angezeigt, sofern sie eingegeben wurde.

### Geändert

- In der Ankerkarte wurde die separate Schaltfläche „Nachbarn“ entfernt: Die
  Nachbarn-Zeile ist jetzt antippbar (mit Pfeil) und öffnet beim Antippen den
  Nachbarn-Bildschirm.
- In der Nachbarn-Auswahl ist jetzt sichtbar, für welchen Anker der Nachbar
  gewählt wird: Titel „Nachbarn auswählen“ und die feste Zeile „Nachbar für
  Anker „X““ darunter.
- Die Entitätskarte hat oben keine Überschrift mehr: Das Typ-Symbol steht jetzt am
  Anfang des editierbaren Namens, sodass der Name nur einmal erscheint.

## [1.5.0+8] - 2026-12-29

### Geändert

- In den Karten von Gegenstand und Box öffnet ein ausgefülltes Feld „Box“/„Anker“
  per Tippen oder langem Tippen die Karte der verknüpften Entität; ein leeres
  Feld öffnet per Tippen den Auswähler.
- In den Box- und Anker-Auswählern ist der aktuelle Wert fett markiert; „+“
  erstellt die Entität und öffnet sofort ihre Karte, und beim Zurückgehen kehrt
  man mit ausgefülltem Feld zur Ausgangskarte zurück.

## [1.4.0+7] - 2026-12-28

### Hinzugefügt

- Interfacesprachen hinzugefügt: Ukrainisch, Kasachisch, Belarussisch, Deutsch,
  Französisch und Spanisch.
- Die Sprachauswahl in den Einstellungen ist jetzt ein Dropdown-Menü; der App-Name im
  Launcher ist lokalisiert, und die neuesten Versionshinweise wurden in alle
  Interfacesprachen übersetzt.
- Export mit einem Tipp nach `Documents/antresol` unter Android 10+; Ordnerwechsel und
  „Speichern unter…“ stehen im Menü „Daten exportieren“ zur Verfügung.
- Eine Karte zum letzten Export in den Einstellungen: Ort, Größe, Inhalt, Warnungen und
  Links zu den vollständigen Ergebnissen und zum Exportprotokoll.
- Aus den Details eines Protokolleintrags kann die Datei sofort importiert werden.
- Import aus dem letzten Export, aus einer anderen Datei oder aus den letzten Kopien;
  Bestätigung mit einer Tabelle „Jetzt / In der Datei“ und einer optionalen
  Sicherungskopie (standardmäßig deaktiviert).
- In den Einstellungen gibt es jetzt die Möglichkeit, den gesamten Katalog zu leeren:
  Entitäten, Tags und Fotos in der Datenbank werden gelöscht; Fotodateien auf dem
  Datenträger bleiben erhalten.

### Geändert

- Neue Dateien heißen `antresol-…`; der Import akzeptiert nur Archive mit der
  Markierungsdatei `.asl`. Alte Kopien ohne sie werden nicht importiert.
- Das Protokoll speichert Größe, URI, Tags, NFC-Tags, Dauer und Versionen; Einträge im
  bisherigen Format werden verlustfrei gelesen.
- Gegenstände haben neue Piktogramme: Im Katalog ist zu sehen, ob ein Gegenstand Fotos
  und eine Beschreibung hat, und die Gegenstandskarte verwendet statt des bisherigen
  Symbols ein eigenes Kontur-Piktogramm.
- Eine Fotobeschriftung wird jetzt unter dem Hauptfoto angezeigt und direkt dort
  bearbeitet – ohne Dialog und ohne Menü durch langes Drücken.
- Die Schaltfläche zum Löschen in einer Karte nennt jetzt den Gegenstand:
  „Gegenstand löschen“, „Box löschen“ oder „Anker löschen“.
- Das Menü für ein unbekanntes NFC-Tag erklärt jetzt, dass das Tag noch nicht
  zugeordnet ist, und bietet die Wahl zwischen Box und Anker – neu erstellen oder
  das Tag mit einem vorhandenen verknüpfen.

## [1.3.0+6] - 2026-12-27

### Hinzugefügt

- Unter „Einstellungen → Über“ gibt es jetzt den Punkt „Neuigkeiten“ mit der
  Versionshistorie.

### Geändert

- Der Punkt „Über“ wurde aus dem Hauptmenü entfernt; der Abschnitt ist jetzt nur in den
  Einstellungen zu finden.
