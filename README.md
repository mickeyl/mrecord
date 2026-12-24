# Bildfang · mrecord

macOS 15 oder neuer. Eine Menüleisten-App mit Systemton, ohne Mikrofon, Cloud oder Konto. AppKit, ScreenCaptureKit und AVKit. Der Swift-Client steuert dieselbe App über einen lokalen CFMessagePort.

## Start

```sh
make run
mrecord status
```

Zum Bauen braucht es Xcode 26 oder neuer mit Swift 6.2 und Icon Composer. `make run` installiert Bildfang.app nach /Applications und mrecord nach ~/.local/bin und startet die App. `make` zeigt alle Ziele. Signiert wird mit Developer ID, sonst mit Apple Development, sonst ad hoc. SIGN_IDENTITY wählt ein bestimmtes Zertifikat.

Fragt macOS trotz erteilter Freigabe erneut, gehört der Eintrag zu einer früheren Signatur. Dann hilft `make reset-permission`, danach einmal neu freigeben.

Tests mit `make test`.

**⌃⌥⌘R** öffnet die Auswahl. Alternativ auf die Sucherecken in der Menüleiste klicken.

- **A · Bereich** Auf einem Display ziehen und loslassen. Esc oder Rechtsklick bricht ab. Die Auswahl ist auf einen Monitor begrenzt.
- **B · Bildschirm** Den gewünschten Monitor im macOS-Dialog auswählen.
- **C · Fenster** Ein oder mehrere Fenster anklicken, Return startet. Die Klickreihenfolge bestimmt die Anordnung.

Mehrere Fenster stehen auf einer virtuellen Bühne nebeneinander, unabhängig von Position, Monitor und Überdeckung. Auf dem Schreibtisch bewegt sich nichts. Wird die Reihe breiter als 8192 Pixel, bricht sie um, erst danach wird skaliert. Angeboten werden Fenster der gerade sichtbaren Schreibtische. Die Bühne behält ihre Größe: Ein verkleinertes Fenster wird zentriert, ein geschlossenes kann als letztes Bild stehen bleiben.

Das langsam pulsierende rote Quadrat zeigt die laufende Aufnahme an (ohne Pulsieren bei »Bewegung reduzieren«). Ein Klick darauf oder erneut **⌃⌥⌘R** stoppt sie. Für Bereiche, Fenster und direkte Monitorwahl braucht Bildfang die Freigabe unter Systemeinstellungen → Datenschutz & Sicherheit → Bildschirm- & Systemaudioaufnahme. Falls macOS dazu auffordert, Bildfang neu starten.

Die Aufnahme enthält den von macOS für die Auswahl gelieferten Systemton. Bei der Fensterwahl kann der Ton anderer Fenster derselben App enthalten sein. Geschützte Inhalte können fehlen. MP4 (HEVC, konstante Qualität) mit bis zu 30 Bildern/s in nativer Pixelgröße, bis zu 20 Megapixel. Farbe wird wie bei Video üblich mit halber Auflösung gespeichert (4:2:0).

Das Original bleibt in `~/Movies/Bildfang`. **Kürzen** öffnet die nativen Schnittgriffe. Schnitt bestätigen und **Exportieren …** wählen. Ein ungekürzter Export kopiert die Datei, ein Schnitt kodiert neu. Frühere Aufnahmen lassen sich mit `open -a Bildfang datei.mp4` wieder öffnen. Originale bei Bedarf im Finder löschen.

## Terminal

```sh
mrecord area
mrecord screen
mrecord windows
mrecord displays --json
mrecord screen --display 9
mrecord status
mrecord stop
```

Die 9 ist ein Beispiel. Aktuelle IDs über `mrecord displays` ermitteln. `toggle` entspricht dem globalen Shortcut. Der Client startet die App bei Bedarf. Der Rückgabewert 0 bestätigt die Annahme eines Befehls. Die Auswahl, die Aufnahme und das Finalisieren laufen asynchron. Erst der Status `recording` bestätigt den Aufnahmestart. Weitere Zustände sind `idle`, `area`, `screen`, `windows`, `starting` und `stopping`. Fehlercodes 1 für Verbindungsfehler, 2 für unpassenden Zustand, 64 für falsche Argumente.

**Bei der Anmeldung öffnen** im Menü startet Bildfang automatisch. Vor dem Entfernen dort abschalten, dann `make uninstall`. Die Aufnahmen bleiben erhalten.
