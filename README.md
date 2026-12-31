# VCPDFR Community Edition

![VCPDFR Community Edition](installer/logo.png)

**Der kostenlose Polizei-Mod für GTA VI auf dem PC.** Tritt deinen Dienst an, fahr Streife, nimm Einsätze über Funk an, kontrolliere Fahrzeuge und verfolge Verdächtige. Dazu kommen SWAT-Einsätze und ein eigener Militärdienst.

*Free police mod for GTA VI on PC: patrols, radio dispatch, traffic stops, pursuits, SWAT and military service. The game texts and the launcher are available in eight languages.*

[Download](https://github.com/menacetopc/VCPDFR-Community-Edition/releases) · [Problem melden](https://github.com/menacetopc/VCPDFR-Community-Edition/issues) · [Credits](CREDITS.md)

> **Stand:** Version 1.0.0 ist in Vorbereitung. Die Änderungen dieser Edition sind noch nicht vollständig im Spiel getestet.

## Inhalt

- [Was ist neu in dieser Edition?](#was-ist-neu-in-dieser-edition)
- [Alle Features](#alle-features)
- [Launcher](#launcher)
- [Installieren](#installieren)
- [Erste Schritte im Spiel](#erste-schritte-im-spiel)
- [Bedienung](#bedienung)
- [Hilfe bei Problemen](#hilfe-bei-problemen)
- [Für Entwickler](#für-entwickler)

## Was ist neu in dieser Edition?

Diese Edition baut auf Leonida Dispatch 1.1.12-fr.3.50 von Fritix auf. Das wurde geändert:

### Festnahmen

| Vorher | Jetzt |
| --- | --- |
| Der Verdächtige war falsch gedreht, die Animationen passten nicht zusammen. | Beide Figuren stehen in der richtigen Position und im richtigen Winkel. |
| Beide standen schon vor der Animation ineinander und stiessen sich weg. | Sie werden erst direkt vor dem Start hingestellt und stossen sich nicht mehr ab. |
| Eine Bewegung konnte die Animation abbrechen. | Laufen, Zielen und Schiessen sind währenddessen gesperrt, die Kamera bleibt frei. |
| Die Festnahme begann aus bis zu 3 m Entfernung. | Du gehst bis auf 1,8 m heran, sonst erscheint ein Hinweis. |
| Bei einem Abbruch blieben die Figuren ineinander stehen. | Beide gehen auf ihren Platz zurück, die Handschellen werden trotzdem angelegt. |

### Funk und Einsätze

- **Anzeige am Waffenrad:** Hältst du LB oder Tab, zeigt ein Funk-Symbol rechts neben dem Rad, wie du den Funk öffnest.
- **Automatische Erkennung:** Die Anzeige wechselt zwischen Controller und Tastatur und zeigt deine eigene Tastenbelegung.
- **Einsätze über Funk:** Am Controller nimmst du Einsätze über das Funkgerät an. Es öffnet sich direkt beim wartenden Einsatz.
- **Kombination gleichzeitig drücken:** LB und Steuerkreuz funktionieren auch, wenn du beide zusammen drückst.

### Drehwinkel

Das Spiel rechnet Winkel in Radiant, der Mod übergab sie an vielen Stellen in Grad. Korrigiert sind:

- Verstärkung, Abschleppwagen, Ambulanz und absichernde Streifenwagen
- Strassensperren, Nagelbänder und geparkte Einheiten
- Helikopter, Unfallszenen sowie Boote und Flugzeuge im Militärdienst
- Fahrzeuge in der Garage und dein herbeigerufenes Auto
- deine Figur beim Durchsuchen eines Fahrzeugs

### Launcher

- Neues Design mit Seitenleiste, eigenem Logo und eigenem Titelbild
- Updates kommen aus diesem Repository
- Einstellungen aus dem Launcher von Leonida Dispatch werden übernommen

## Alle Features

### Streife und Karriere

- Dienstantritt auf der Wache, wahlweise als normale Streife oder SWAT-Einheit
- 9 Ränge vom Cadet bis zum Captain, mit Erfahrung, Geld und Ruf
- Freie Streife, Aufgaben für die Schicht und ein Bericht am Dienstende
- Regeln für den Einsatz von Gewalt: Unberechtigte Festnahmen kosten Erfahrung
- Partner, der mitfährt, aussteigt und in Gefechten hilft

### Funk und Zentrale

- Handfunkgerät als Menü für Zentrale, Bürger, Verstärkung, Dienst, Fahrzeug und Einstellungen
- Einsätze annehmen, ablehnen, anfordern oder gezielt auswählen
- Funkcodes, Verfügbarkeit und Verlauf der letzten Meldungen
- Kennzeichenabfrage, Fahndungen und Notruf für Officers in Gefahr
- Meldungen während der Anfahrt, die den Einsatz verändern können

### 39 Einsatzarten

| Bereich | Beispiele |
| --- | --- |
| Verkehr | Rotlichtverstoss, Raser, Alkohol am Steuer, Geisterfahrer, illegales Rennen, Unfall, Fahrerflucht |
| Fahndung | gestohlenes Fahrzeug, gesuchte Person, Fluchtwagen, laufende Verfolgung |
| Zu Fuss | Ladendiebstahl, Entreissdiebstahl, Ruhestörung, Betrunkene, verdächtige oder bewaffnete Personen, Einbruch |
| Bewaffnete Lagen | Bankalarm, Schiesserei an Tankstelle oder Geschäft, Bandenkrieg, Hinterhalt, Officer in Not |

Situationen laufen nicht immer gleich ab: Verdächtige ergeben sich, fliehen erneut, greifen an oder laufen zu Fuss davon. In Gefechten können weitere Gegner und Schützen auf Dächern auftauchen.

### Verkehrskontrollen und Festnahmen

- Fahrzeuge anhalten, der Fahrer parkt am Strassenrand
- Ausweis, Führerschein, Kennzeichen und Haftbefehle prüfen
- Befragen, Alkoholtest, Person und Fahrzeug durchsuchen
- Verwarnen, Bussgeld ausstellen, festnehmen oder laufen lassen
- Mit der Waffe zielen und Befehle geben
- Gefangene selbst zur Wache fahren oder abholen lassen

### Verstärkung und Rettungskräfte

- Streifen, Verfolgungseinheiten und SWAT
- Helikopter und Strassensperren mit Nagelbändern *(experimentell)*
- Ambulanz, Abschleppwagen und Gefangenentransport
- Einheiten, die am Einsatzort bleiben und dir bei Ortswechseln folgen

### SWAT / NOOSE

- Nur gefährliche Einsätze
- Schwere und leichte Einsatzkleidung
- Karabiner mit Zubehör und Dienstpistole
- Gepanzerte Fahrzeuge mit wählbarer Lackierung

### Militärdienst *(experimentell)*

- Eigener Dienst auf der Mile Zero Air Station mit eigenen Rängen und eigener Anzeige
- Kampfjet und drei Helikopter
- 18 Missionen, zum Beispiel Eskorte, Seenotrettung, Luftkampf, Aufklärung und entführte Flugzeuge
- Funkverhandlungen, deren Ausgang du beeinflusst

### Garage, Waffen und Kleidung

- Polizeifahrzeuge in mehreren Kategorien, inklusive Motorrad
- Vorschau vor dem Kauf, Lackierungen und Anbauteile
- Lichtbalken, Lichtmuster, Sirene und ausweichender Verkehr
- Waffenkammer mit Zubehör
- Umkleide mit Uniformen, Schutzweste, Heilung und Munition
- Schnellreparatur vor Ort für 100 $

### Sprachen und Leistung

- Texte: Deutsch, Englisch, Französisch, Spanisch, Vereinfachtes Chinesisch, Russisch, Ukrainisch und Türkisch
- Funkstimmen: Deutsch, Englisch, Französisch, Spanisch und Chinesisch, getrennt wählbar
- Modus für schwache PCs mit weniger Verdächtigen und Einheiten

## Launcher

![Startseite](docs/launcher.png)

- Installiert, aktualisiert und entfernt den Mod, deine Karriere bleibt erhalten
- Richtet VISE automatisch ein, wenn es fehlt
- Findet den Ordner deines Builds und erklärt, was nicht passt
- Prüft Downloads vor dem Installieren
- Stellt Optionen, Tasten, Text- und Funksprache ein

| Einstellungen | Steuerung |
| --- | --- |
| ![Einstellungen](docs/launcher-einstellungen.png) | ![Steuerung](docs/launcher-steuerung.png) |

## Installieren

**Voraussetzungen:** Windows, GTA VI in der Version `1.0.2.1` und ein unterstützter Build wie LARP oder Vodka. [VISE](https://github.com/letilav0/VISE) ab 0.8.0 installiert der Launcher bei Bedarf.

1. Lade den Launcher aus den [Releases](https://github.com/menacetopc/VCPDFR-Community-Edition/releases) herunter und schliess das Spiel.
2. Wähle Textsprache, Funksprache und Tastatur.
3. Wähle den Ordner deines **Builds**. Das ist nicht der Ordner von GTA VI, sondern der mit `larp.exe`, `vodka.exe` oder dem Programm deines Builds.
4. Klick auf **Mod installieren**, dann auf **Spiel starten**.

**Du hast Leonida Dispatch schon installiert?** Installiere einfach darüber. Beide Mods nutzen dieselben Dateien und können nicht gleichzeitig laufen.

## Erste Schritte im Spiel

1. Fahr zu einer Polizeiwache, öffne den Funk und tritt den Dienst an.
2. Wähle Streife, Uniform, Waffen und Fahrzeug.
3. Warte auf einen Funkspruch oder fordere selbst einen Einsatz an.
4. Folge der Markierung und kläre die Lage. Verstärkung rufst du über Funk.
5. Schliess den Einsatz ab und steig im Rang auf.

## Bedienung

| Aktion | Controller | Tastatur |
| --- | --- | --- |
| Funk öffnen | LB halten, dann Steuerkreuz unten | F6 |
| Einsatz annehmen | über Funk, erste Zeile | Alt + Y |
| Einsatz ablehnen | über Funk, zweite Zeile | Alt + N |
| Fahrzeug anhalten, ansprechen | Steuerkreuz links | Alt + R |
| Person in der Nähe ansprechen | Y | Alt + R |
| Befehl geben, aus der Nähe festnehmen (beim Zielen) | X | Alt + G |
| Verstärkung | über Funk | Alt + B |
| Gefangenentransport | RB + Steuerkreuz rechts | Alt + T |
| Einsatz beenden | LB + Steuerkreuz links | Alt + X |
| Warnlichter | RB + Steuerkreuz hoch oder L3 | Q (AZERTY: A) |
| Sirene | RB + Steuerkreuz unten | G |

**Im Militärdienst**

| Aktion | Controller | Tastatur |
| --- | --- | --- |
| Mission annehmen | Steuerkreuz rechts | Alt + Y |
| Mission ablehnen | LB + Steuerkreuz links | Alt + N |
| Täuschkörper | RB + Steuerkreuz unten | Alt + B |
| Per Funk antworten | Steuerkreuz links, hoch oder rechts | 1, 2 oder 3 |

Die Tasten der Tastatur änderst du im Launcher oder im Funk unter **Einstellungen**. Für den Funk am Controller stehen auch LB + R3 und LB + View zur Wahl.

## Hilfe bei Problemen

- **Mod lädt nicht:** Prüf im Launcher, ob der richtige Build-Ordner gewählt ist, und installiere den Mod neu.
- **Funk-Symbol liegt falsch:** Position und Taste des Waffenrads stehen oben in `scripts/lib/leonida_dispatch/affichage/roue.luau`.
- **Fehler melden:** Erstell ein [Issue](https://github.com/menacetopc/VCPDFR-Community-Edition/issues) mit deinem Build, der Mod-Version, den Schritten zum Fehler und der Datei `vise.log`. Entferne vorher persönliche Angaben und Pfade.
- **Virenscanner:** Einzelne Scanner können den Launcher melden. Der Quellcode liegt offen in diesem Repository, nur das Plugin `leonida_native.asi` stammt fertig kompiliert aus dem ursprünglichen Projekt.

## Für Entwickler

| Ordner | Inhalt |
| --- | --- |
| `scripts/` | der Mod in Luau, mit Bildern und Funkstimmen |
| `plugins/`, `plugins-source/` | die Plugins und ihr Quellcode |
| `locales/` | alle Übersetzungen |
| `installer/` | der Launcher |
| `tests/`, `tools/` | Tests und Werkzeuge |

Ordner und Dateien im Mod heissen weiterhin `leonida_dispatch`, weil die Plugins und die gespeicherte Karriere diesen Namen brauchen. Mehr steht in der [Anleitung zum Mod](GUIDE-DU-MOD.md) (Französisch).

**Neue Version veröffentlichen**

1. Trag die neue Nummer in `mods.json` ein und beschreib die Änderungen in `RELEASE-NOTES.md`.
2. Erstell einen Tag mit derselben Nummer, zum Beispiel `v1.0.1`. GitHub baut dann den Launcher und veröffentlicht ihn.

## Lizenz und Credits

[GPL-3.0](LICENSE). Diese Edition basiert auf [Leonida Dispatch](https://github.com/Fritix8477/leonida-dispatch) von **Fritix**, das aus Leonida Patrol von **Zockernext** entstanden ist. Alle Beteiligten stehen in den [Credits](CREDITS.md).

Unabhängiges Community-Projekt, nicht mit Rockstar Games oder Take-Two Interactive verbunden.

Powered by Claude
