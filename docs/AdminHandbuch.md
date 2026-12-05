# sqmRobocopyGui - Handbuch

Stand: 2026-12-05, sqmRobocopyGui 0.1.6.0, robocopy-Optionen von Windows 11 24H2 / Server 2025.

Die Oberflaeche ist englisch (en-US). Dieses Handbuch nennt Schaltflaechen, Beschriftungen und
Meldungen so, wie sie in der GUI stehen.

## 1. Zweck

robocopy ist das Standardwerkzeug fuer grosse Kopien, Spiegelungen und Migrationen unter
Windows, hat aber knapp hundert Optionen mit eigener Syntax (`/COPY:DAT`, `/RH:2200-0600`,
`/MAXAGE:20260101`). Typische Fehler fallen erst beim Lauf auf: `"C:\Ziel\"` in
Anfuehrungszeichen (der Backslash maskiert das Anfuehrungszeichen, robocopy meldet "Ungueltiger
Parameter"), `/MIR` auf das falsche Ziel, kein `/R` (eine gesperrte Datei wird eine Million Mal
im Abstand von 30 Sekunden wiederholt), Protokolldatei voller Prozentangaben.

sqmRobocopyGui baut den Aufruf per Mausklick zusammen, erklaert jede Option, prueft die
Kombination sofort, gibt das Ergebnis als Kommandozeile, Batch, PowerShell oder geplante Aufgabe
aus und fuehrt robocopy auf Wunsch direkt aus, zuerst als Trockenlauf.

## 2. Start und Installation

| Weg | Befehl |
|---|---|
| Ohne Installation | `Start-sqmRobocopyGui.cmd` im Modulordner doppelklicken |
| Installation (Gallery) | `Install-Module sqmRobocopyGui -Scope CurrentUser`, danach `Show-sqmRobocopyGui` |
| Installation (Repository) | `Install.cmd` (immer fuer alle Benutzer, fordert UAC an) |
| Nach Installation | Startmenue-Eintrag `sqmRobocopyGui` (legt `Install.cmd` an) oder `Show-sqmRobocopyGui`, optional `-Source`, `-Destination`, `-CommandLine` |

Voraussetzungen: Windows PowerShell 5.1 oder PowerShell 7 unter Windows, .NET Framework 4.5.
Keine weiteren Module; robocopy.exe ist Teil von Windows. Fuer `/B`, `/ZB`, `/COPYALL` und
`/COPY` mit S, O oder U die GUI als Administrator starten (die Titelleiste zeigt
`[Administrator]`).

## 3. Aufbau der Oberflaeche

![sqmRobocopyGui: Kategorienliste, Optionen mit Kurzhilfe, Befehl als Batch, Pruefliste mit Hinweis zu /MIR](sqmRobocopyGui-gui.png)

1. **Source and destination**
    - **Folder...** oeffnet den Explorer-Ordnerdialog mit Adressleiste und Schnellzugriff (auch
      unter PowerShell 5.1, dort sonst nur der alte Baumdialog). Er startet im aktuellen Pfad
      bzw. dessen naechstem vorhandenen Elternordner.
    - **Drag & Drop**: Ordner aus dem Explorer auf **Source** oder **Destination** ziehen. Eine gezogene
      Datei setzt deren Ordner; auf der Quelle wird zusaetzlich der Dateiname in **Files** eingetragen.
    - Die Klappliste merkt sich die letzten 15 Quellen und Ziele (`%APPDATA%\sqmRobocopyGui\config.json`,
      gespeichert beim Ausfuehren).
    - **Open** zeigt den Ordner im Explorer, **Swap** vertauscht Quelle und Ziel.
    - Rechts steht der Pfadstatus: *exists*, *new - will be created* (Ziel), *not found*
      (Quelle) oder *no response (network?)*. Die Pruefung laeuft mit 1,5 s Zeitlimit,
      eine nicht erreichbare Freigabe friert das Fenster also nicht ein.
    - **Files**: Namen oder Platzhalter, mehrere mit `;` getrennt, leer = alle (**All (\*.\*)**
      leert das Feld). **Files...** waehlt Dateien per Dialog (nur die Namen werden uebernommen; liegen sie in einem anderen
      Ordner als der Quelle, bietet die GUI an, die Quelle umzustellen).
2. **Werkzeugleiste**: **Preset**, **Import command...**, **Open RCJ...**, **Reset** (alle Optionen
   leeren, Pfade bleiben), **Load...** / **Save...** fuer Einstellungen, Anzahl gesetzter Optionen
   (`n option(s) set`), Meldungen.
3. **Optionen** links: Kategorienliste wie im Optionen-Dialog von Visual Studio (Copy, File info &
   attributes, Delete & move, File selection, Retry, Throttling & schedule, Logging, Job file),
   die Zahl zeigt die gesetzten Optionen je Kategorie. Jede Zeile hat eine Kurzhilfe, die vollstaendige Hilfe
   steht unten und im Tooltip. Gesetzte Optionen sind fett, loeschende (`/MIR`, `/PURGE`, `/MOV`,
   `/MOVE`) orange.
4. **Ausgabe** rechts: Format, die Umschaltflaechen **Command** und **Run / log**, Aktionen,
   Fortschritt, Pruefliste.

### Eingabearten

| Art | Beispiel | Bedienung |
|---|---|---|
| Schalter | `/E`, `/XO`, `/NP` | Haekchen |
| Zahl | `/R:3`, `/LEV:2`, `/IPG:50` | Zahl eintragen |
| optionaler Wert | `/MT`, `/MT:16`, `/SPARSE:N`, `/LFSM:5G` | Haekchen, Wert leer bzw. `(default ...)` = robocopy-Standard |
| Buchstaben | `/COPY:DATS`, `/DCOPY:DAT`, `/XA:SH` | Buchstaben ankreuzen, Tooltip erklaert jeden |
| Groesse | `/IoRate:50M`, `/Threshold:1G` | n oder n mit K, M, G |
| Bytes | `/MAX:1048576` | nur Zahl, robocopy kennt hier kein K/M/G |
| Alter | `/MAXAGE:7`, `/MINAGE:20260101` | unter 1900 = Tage, sonst JJJJMMTT |
| Zeitfenster | `/RH:2200-0600` | hhmm-hhmm, ueber Mitternacht erlaubt |
| Liste | `/XF *.tmp Thumbs.db`, `/XD ~snapshot` | mit `;` trennen, **...** waehlt Dateien bzw. Ordner (Mehrfachauswahl mit Strg) |
| Pfad | `/LOG:C:\Logs\x.log`, `/SAVE:...` | **...** oeffnet den Speichern- bzw. Oeffnen-Dialog |

Fuer `/XD` werden Unterordner der Quelle als Name eingetragen, andere Ordner mit vollem Pfad.

### Sich ausschliessende Optionen

Wer eine Option einer Gruppe setzt, nimmt die anderen zurueck:
`/S` `/E` `/MIR` · `/Z` `/B` `/ZB` · `/COPY` `/SEC` `/COPYALL` `/NOCOPY` · `/DCOPY` `/NODCOPY` ·
`/MOV` `/MOVE` · `/A` `/M` · `/LOG` `/LOG+` `/UNILOG` `/UNILOG+`.

## 4. Vorlagen

| Vorlage | Optionen | Wirkung |
|---|---|---|
| Copy folder (with subfolders) | `/E /DCOPY:DAT /MT /R:3 /W:5` | Der Normalfall: kopiert alles inklusive leerer Unterordner, Ordnerzeitstempel bleiben erhalten, mehrere Threads, bei Fehlern 3 Versuche im Abstand von 5 Sekunden. Loescht im Ziel nichts. |
| Mirror /MIR (destination = copy of source) | `/MIR /DCOPY:DAT /MT /XJ /R:3 /W:5` | Macht das Ziel zum exakten Abbild der Quelle. **Loescht im Ziel alles, was in der Quelle fehlt.** Junction Points werden ausgelassen, damit keine Schleifen entstehen. |
| Add new files only (overwrite nothing) | `/E /XO /XC /XN /R:3 /W:5` | Kopiert nur Dateien, die im Ziel noch nicht existieren. Aeltere, geaenderte und neuere Dateien im Ziel bleiben unangetastet. |
| Move (files and folders) | `/MOVE /E /R:3 /W:5` | Kopiert und loescht danach in der Quelle, Dateien und Ordner. |
| Server migration with permissions (admin) | `/MIR /COPYALL /DCOPY:DAT /ZB /MT:32 /XJ /R:1 /W:1 /NP` | Fuer Umzuege (Administrator). Kopiert zusaetzlich NTFS-Rechte, Besitzer und Ueberwachung und liest ueber den Sicherungsmodus auch Dateien, auf die kein Zugriff besteht. 32 Threads, eine Wiederholung, keine Prozentanzeige im Protokoll. Spiegelt, **loescht also im Ziel**. |
| NAS / Linux share | `/E /FFT /DST /Z /XJ /R:3 /W:10` | Fuer Ziele mit ungenauen Zeitstempeln: `/FFT` toleriert 2 Sekunden, `/DST` gleicht die Sommerzeit-Verschiebung aus, `/Z` macht Kopien wiederaufnehmbar. |
| Large files (VHDX, ISO, backups) | `/E /J /R:3 /W:10` | `/J` kopiert ohne Systempuffer. Das schont den Arbeitsspeicher und ist bei sehr grossen Dateien (VHDX, ISO, Backups) schneller. |
| Distribute SQL backups (\*.bak, \*.trn) | Dateien `*.bak; *.trn`, `/S /J /XO /R:3 /W:10` | Kopiert nur Backup-Dateien, durchsucht Unterordner ohne leere anzulegen, ueberspringt Dateien, die im Ziel neuer sind, ungepuffert fuer grosse Dateien. |
| Slow WAN link | `/E /Z /COMPRESS /MT:4 /R:10 /W:30` | Wiederaufnahmefaehig, komprimiert bei der Uebertragung (`/COMPRESS`, nur mit SMB-Kompression), wenige Threads, grosszuegige Wiederholung: 10 Versuche im Abstand von 30 Sekunden. |
| Folder structure only (no files) | `/E /XF * /R:1 /W:1` | Legt den Ordnerbaum im Ziel an, kopiert aber keine Datei, weil alle per `/XF *` ausgeschlossen sind. |
| Dry run: list only | `/E /L /R:1 /W:1` | `/L` zeigt nur an, was kopiert wuerde, und aendert nichts. Geeignet, um eine andere Einstellung vorher zu pruefen. |

Die Vorlagen Mirror, Move und Server migration koennen Daten loeschen; vor dem echten Lauf fragt die GUI wie ueblich nach.

Eine Vorlage ersetzt alle Optionen, behaelt aber Quelle, Ziel, Protokolldatei und (sofern die
Vorlage keine eigenen setzt) die Dateimuster.

## 5. Pruefung

Unten rechts stehen Befunde vom Typ **Error** (robocopy wuerde den Aufruf ablehnen oder er
widerspricht sich) und **Warning** (zulaessig, aber riskant oder vermutlich nicht gewollt).
Doppelklick springt zur Option. Rechts neben den Aktionen steht die Zusammenfassung, z.B.
`valid, 1 warning(s)` oder `2 error(s), 1 warning(s)`.

Fehler, unter anderem:

- Quelle oder Ziel fehlt (ausser mit `/NOSD` / `/NODD`), Quelle = Ziel, Platzhalter im Pfad
- Quelle liegt im Ziel und `/MIR` oder `/PURGE` ist gesetzt (wuerde das Ziel bis auf die Quelle
  leeren)
- mehrere Optionen einer exklusiven Gruppe
- Wertebereiche und Formate: `/MT` 1-128, `/MAX` und `/MIN` nur Bytes, `/MIN` groesser `/MAX`,
  gueltiges Datum bei `/MAXAGE` u.a., `/RH`-Format, erlaubte Buchstaben bei `/COPY` usw.
- `/MT` mit `/IPG` oder `/EFSRAW`

Hinweise, unter anderem:

- `/MIR`, `/PURGE`, `/MOV`, `/MOVE` loeschen (entfaellt mit `/L`); `/MIR` auf eine Laufwerks-
  oder Freigabewurzel
- Ziel liegt in der Quelle (Kopie in sich selbst)
- kein `/R`; `/MON` oder `/MOT` (robocopy endet nicht); `/REG` aendert die Standardwerte
- Protokolldatei ohne `/NP`; `/TEE`, `/PF`, `/XX`, `/Threshold` ohne ihre Partneroption
- relative Pfade, Pfade in Dateimustern
- Optionen, die Administratorrechte brauchen

Vor dem echten Lauf prueft die GUI zusaetzlich, ob die Quelle erreichbar ist und das
Ziellaufwerk bzw. die Zielfreigabe existiert.

## 6. Ausgabeformate

| Format | Inhalt |
|---|---|
| Command line | eine Zeile `robocopy ...`, nur noetige Anfuehrungszeichen |
| Batch (.cmd) | `chcp 65001` (Umlaute in Pfaden), `%` als `%%`, Exitcode-Auswertung: 0-7 = OK und `exit /b 0`, ab 8 = Fehler mit dem Exitcode |
| PowerShell | Argument-Array, `& robocopy.exe @robocopyArgs`, `throw` ab Exitcode 8 |
| Scheduled task | PowerShell-Skript mit `Register-ScheduledTask`: **Name** (automatisch "Robocopy *Quelle* to *Ziel*"), **Folder** in der Aufgabenplanung (Standard `\sqmRobocopy\`), **Account**, **Schedule** |

Verzeichnisse werden immer ohne abschliessenden Backslash geschrieben, Laufwerkswurzeln als `D:\`
ohne Anfuehrungszeichen.

**Scheduled task**

- **Account** `SYSTEM`: laeuft ohne Anmeldung, Netzwerkfreigaben mit dem Computerkonto
  (`DOMAENE\RECHNER$`), Anlegen nur als Administrator.
- **Account** = aktueller Benutzer (die Liste zeigt dessen Namen): laeuft nur, solange der Benutzer angemeldet ist, mit dessen
  normalen Rechten; kann ohne Administratorrechte angelegt werden.
- **Schedule**: `no schedule` (nur manuell), `once`, `daily`, `weekly` (Tage Mo bis Su
  waehlbar), `interval` (alle n Minuten ab einer Uhrzeit).
- Einstellungen: verpasste Laeufe nachholen, keine parallele Instanz, Laufzeitgrenze 72 Stunden.
- Existiert eine Aufgabe gleichen Namens, bricht das Skript ab und aendert nichts.
- In der Aufgabenplanung bedeutet "Letztes Ergebnis" 0x0 bis 0x7 Erfolg, ab 0x8 Fehler.

**Create task...** fuehrt das Skript nach Rueckfrage direkt aus.

## 7. Ausfuehren

- **Dry run (/L)** oder **F5**: robocopy listet nur auf, was passieren wuerde. Es wird
  nichts kopiert, geloescht oder geaendert.
- **Run** oder **Strg+F5**: vorher eine Rueckfrage. Bei `/MIR`, `/PURGE`, `/MOV`,
  `/MOVE`, `/MON` und `/MOT` nennt sie ausdruecklich, was geloescht wird bzw. dass der Lauf nicht
  von selbst endet; "No" ist dann vorausgewaehlt.
- Bei Fehlern in der Pruefliste startet nichts.
- **Run / log** zeigt robocopys Ausgabe live und farbig: neue Dateien gruen, aeltere bzw.
  geaenderte blau, `*EXTRA` (wird von `/MIR` geloescht) orange, Fehler rot. Die Ausgabe von
  robocopy.exe selbst ("New File", Zusammenfassung) erscheint in der Anzeigesprache von Windows,
  auf einem deutschen System also deutsch; die Zeilen der GUI sind englisch.
- Darunter: Fortschrittsbalken der aktuellen Datei, Laufzeit und Dateiname.
- **Cancel** beendet robocopy sofort.
- Am Ende steht der Exitcode als Text, z.B. "Exit code 3 after 00:01:12: files copied, extra
  files/directories in the destination". Beim Trockenlauf beginnt die Zeile mit "Dry run".
- Ist eine Protokolldatei gesetzt, ergaenzt die GUI `/TEE`, damit die Ausgabe trotzdem im Fenster
  erscheint (nur fuer diesen Lauf, nicht im angezeigten Befehl).

| Exitcode | Text in der GUI | Bedeutung |
|---|---|---|
| 0 | nothing to do | nichts zu tun, Quelle und Ziel sind synchron |
| 1 | files copied | Dateien kopiert |
| 2 | extra files/directories in the destination | zusaetzliche Dateien/Verzeichnisse im Ziel |
| 4 | mismatched files/directories | abweichende Dateien/Verzeichnisse (Mismatch) |
| 8 | some files/directories could NOT be copied | einige Dateien/Verzeichnisse konnten nicht kopiert werden |
| 16 | fatal error | schwerer Fehler, nichts kopiert (Parameter, Zugriff, Pfad) |

Die Werte sind eine Bitmaske: 3 = 1 + 2. Alles unter 8 ist Erfolg.

## 8. Importieren, Speichern, Laden

- **Import command...**: eine vorhandene robocopy-Zeile einfuegen (cmd, Batch mit
  `^`-Fortsetzung, PowerShell mit Hochkomma-Argumenten). Steht in der Zwischenablage eine
  robocopy-Zeile, ist sie schon eingetragen. Unbekannte Optionen werden gemeldet und
  uebersprungen.
- **Open RCJ...**: eine mit `/SAVE` gespeicherte Auftragsdatei einlesen. robocopy schreibt
  diese Dateien je nach Umgebung in der OEM-, ANSI- oder UTF-8-Kodierung; die GUI erkennt das.
  Hinweis: robocopy speichert dort u.a. `/MT`, `/IoRate` und `/LFSM` nicht mit.
- **Save... / Load...**: Pfade, Optionen, Ausgabeformat und Aufgaben-Einstellungen als
  JSON, z.B. um Standard-Konfigurationen im Team zu teilen.
- **Copy / Save as...**: den angezeigten Befehl in die Zwischenablage bzw. als `.cmd`
  (UTF-8 ohne BOM, passend zu `chcp 65001`) oder `.ps1` (UTF-8 mit BOM) speichern.

## 9. Skripting

```powershell
$p = @{ Source = 'D:\Daten'; Destination = '\\nas\backup\Daten'; MIR = $true; MT = 16
        R = 3; W = 5; XD = '$RECYCLE.BIN; System Volume Information'; LOG = 'C:\Logs\daten.log'; NP = $true }

Test-sqmRobocopyParameter -Parameter $p -CheckPath
New-sqmRobocopyCommand -Parameter $p -Format Batch
New-sqmRobocopyCommand -Parameter $p -Format ScheduledTask -ScheduleType Weekly -ScheduleWeekDays Saturday -ScheduleTime 23:00
& robocopy.exe @(New-sqmRobocopyCommand -Parameter $p -Format Arguments)
ConvertFrom-sqmRobocopyExitCode $LASTEXITCODE
ConvertFrom-sqmRobocopyCommand 'robocopy D:\A E:\A /MIR /R:3'
```

Schluessel im Hashtable: `Source`, `Destination`, `Files` und jede Option ohne Schraegstrich
(`'LOG+'`, `'A-'` in Anfuehrungszeichen). Schalter als `$true`, optionale Werte als `$true` oder
Wert, Listen als Array oder `;`-getrennt.

## 10. Tests

```powershell
.\Tests\Test-sqmRobocopyGui.ps1
```

Der Test laesst robocopy jede Option selbst auswerten (mit `/QUIT`), fuehrt Kommandozeile, Batch
und PowerShell-Skript gegen einen Testordner mit Leerzeichen, Umlaut und `%` im Namen aus, liest
von robocopy geschriebene RCJ-Dateien ein und bedient die GUI inklusive Trockenlauf, Lauf und
Abbruch. Ausserdem prueft er, dass die Oberflaeche durchgehend englisch ist: alle Beschriftungen,
Schaltflaechen, Tooltips, Klapplisten, Spaltenkoepfe, Hilfetexte, Vorlagen, Pruefmeldungen, die
Kommentare der erzeugten Skripte und die eigenen Protokollzeilen der GUI. Kommt mit einem neuen Windows-Release eine neue robocopy-Option hinzu, gehoert sie in
`Private\srgParameters.ps1`.
