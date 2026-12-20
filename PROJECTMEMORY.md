# PROJECTMEMORY – Media Downloader

## Aktueller Stand / Übergabe (2026-12-20)
- Code-Review + Bugfix-Runde durch Claude gemacht. Geändert: `core/MediaDownloader.ps1`, `core/Setup-Dependencies.ps1`.
- Enthält auch die vorher schon uncommittete Playlist-Import-Funktion (von Gemini begonnen), jetzt repariert.
- Getestet: Syntax-Parse beider Skripte, echter Download-Test der neuen Worker-Engine (MP3 mit eigenem Titel/Künstler inkl. Umlauten, getrimmtes MP4, Fehlerfall), GUI-Smoke-Test per UI-Automation (Links hinzufügen, Metadaten laden).
- **Nicht** getestet: Playlist-Import in der GUI, Toast-Benachrichtigung, Auto-Update-Popup, deno-Download im Setup.
- User hat getestet: Download funktioniert. Danach (2026-12-20) ergänzt: Version auf **1.1.1** gehoben (`$AppVersion` + `version.json` mit Changelog), animierte Punkte im Karten-Status (Phasen-Namen wie „Merging video + audio…“, „Writing tags…“), Statuszeile + Footer zeigen „Downloading 2 of 5…“ bzw. „2/5 • Titel“ statt hängendem „Starting download queue...“.
- v1.1.1 committet (`cdbe15c`) und am 2026-12-20 auf GitHub `main` gepusht – Nutzer bekommen das Update-Popup. Hinweis: Jeder Push von `version.json` mit höherer Version löst bei allen Nutzern das Update-Popup aus.

## Behobene Fehler (2026-12-20)
- yt-dlp wurde bei JEDEM Start neu heruntergeladen und direkt überschrieben → jetzt `yt-dlp -U` max. 1x/Tag (Stempel `core/last-tool-update.log`); Setup lädt in Temp-Datei und ersetzt erst danach.
- Künstlername aus einem Wort (z. B. „Queen“) wurde nie gesetzt (yt-dlp hielt ihn für einen Feldnamen); außerdem wurde immer der Kanalname als Artist erzwungen → nur noch bei manueller Änderung, korrekt escaped.
- Eigener Titel als Dateiname ohne Bereinigung (`/ : ? *` kaputt) → jetzt über `--parse-metadata` in `%(title)s`, auch ID3-Titel wird gesetzt.
- Trim-„Cleanup“ löschte evtl. fremde ältere Dateien mit gleichem Namen → entfernt.
- „Download All“ lud bereits fertige Einträge erneut → fertige werden übersprungen, fehlgeschlagene erneut versucht.
- Fehlermeldungen von yt-dlp werden jetzt angezeigt (Karte + Tooltip), Abschluss-Meldung zählt OK/Fehler.
- Hintergrund-Runspaces/Timer leakten (PowerShell-Scoping in Timer-Handlern) → gemeinsamer RunspacePool (max. 4) + Aufräumen im Main-Timer.
- Thumbnails für Nicht-YouTube-Seiten waren kaputt (YouTube-URL aus fremder ID gebaut).
- Argument-Quoting kaputt bei Pfaden mit `\` am Ende; Dateipfad jetzt zuverlässig via `--print-to-file after_move:filepath`.
- Toast-Benachrichtigung wurde von Windows verworfen (unregistrierte AppID) → PowerShell-AppID.
- Update-Check blockierte UI offline bis ~100 s → 6 s Timeout.
- Playlist-Import: stderr-Deadlock-Risiko, Abbrechen nicht möglich, setzte globales Cancel-Flag zurück.

## Entscheidungen
- JS-Runtime für YouTube (yt-dlp verlangt seit 2025.11 deno/node): Reihenfolge `bin\deno.exe` → deno im PATH → node im PATH; Setup lädt deno nur, wenn nichts davon da ist.
- 1080p/720p bevorzugen H.264 (avc1) für maximale Abspielbarkeit; „Best Quality“ bleibt unverändert (kann VP9/AV1 sein).
- Untertitel: `--write-subs --write-auto-subs --sub-langs de,en`.

## Vorlieben des Users
- Will sichtbares Lebenszeichen, wenn das Tool arbeitet (Animation statt stehender 100 %).
- Erwartet, dass Version erhöht wird, wenn Änderungen gemacht werden.

## Bekannte Einschränkungen
- Vimeo verlangt seit kurzem Login (Cookies) – nicht vom Tool lösbar ohne Cookie-Option.
- Skriptdateien müssen ASCII bleiben (PS 5.1 liest BOM-lose Dateien als ANSI).

## Referenzen
- Repo: github.com/aowblacky/MediaDownloader (Auto-Update zieht `main`-ZIP).
- Start: `MediaDownloader.bat` → `core/launcher.vbs` → `core/MediaDownloader.ps1`.
