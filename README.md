# Fitness Tracker

Eine Flutter-App (Android + iOS) zum Tracken von **Ernährung (inkl. Barcode-Scan)**,
**Gym-Training mit wiederholbaren Plänen**, **Läufen (manuell oder per Strava-Import)**
und deinem **Fortschritt** (Gewicht, Trainingsvolumen, persönliche Rekorde, Kalorientrend).

Die App ist **lokal-first** (alle Daten in einer SQLite-Datenbank auf dem Gerät) und so
gebaut, dass eine **Cloud-Synchronisierung später** ohne Neubau ergänzt werden kann.

---

## Funktionen

| Bereich | Was geht |
|---|---|
| **Ernährung** | Tagebuch pro Tag & Mahlzeit, **Barcode-Scan** → Nährwerte aus [Open Food Facts](https://world.openfoodfacts.org), lokale Suche, Schnell-Eintrag |
| **Training** | Übungs-Bibliothek (vorbefüllt + eigene), **wiederholbare Pläne**, Live-Session-Logger (Sätze, Wdh., Gewicht), Verlauf |
| **Aktivität** | Läufe manuell eintragen oder **aus Strava importieren** (OAuth, Duplikat-Schutz) |
| **Fortschritt** | Gewichtskurve, Kalorientrend, Trainingsvolumen, persönliche Rekorde (`fl_chart`) |

---

## Tech-Stack

- **Flutter** (stable) · **Dart 3**
- **Riverpod** – State-Management
- **Drift** (SQLite) – typsichere, reaktive lokale Datenbank
- **go_router** – Navigation (5-Tab-Bottom-Nav)
- **mobile_scanner** – Barcode-Scan
- **fl_chart** – Diagramme
- **flutter_web_auth_2** + **flutter_secure_storage** – Strava-OAuth & Token-Speicher
- **http** – Open Food Facts & Strava REST

## Projektstruktur (feature-first)

```
lib/
  core/        # database (Drift), routing, theme, di, utils, shared widgets
  features/
    nutrition/   # Ernährung   (data | domain | presentation)
    workouts/    # Training
    activities/  # Läufe / Strava
    progress/    # Fortschritt
    home/        # Today-Dashboard + Bottom-Nav-Shell
```

**Regel:** `presentation` greift nie direkt auf DB/HTTP zu, sondern nur über
Repository-Interfaces (per Riverpod-Provider). Genau das macht Cloud-Sync später möglich.

### Sync-Vorbereitung
Jede Nutzerdaten-Tabelle hat `id` (UUID), `createdAt`, `updatedAt`, `dirty`,
`deletedAt` (Soft-Delete) und `remoteId`. Ein späterer `SyncService` kann
geänderte Zeilen (`dirty`) pushen und Remote-Änderungen per `updatedAt` mergen –
ohne Schema- oder UI-Änderungen.

---

## Loslegen

Voraussetzung: [Flutter SDK](https://docs.flutter.dev/get-started/install) installiert.

```sh
flutter pub get
dart run build_runner build      # generiert app_database.g.dart (Drift)
flutter run
```

Nach Änderungen an Drift-Tabellen den Codegen erneut ausführen (oder dauerhaft):

```sh
dart run build_runner watch
```

> Die generierten Dateien (`*.g.dart`) sind eingecheckt, damit Klonen/CI ohne
> zusätzlichen Schritt bauen. Nach Tabellenänderungen neu generieren und mit committen.

---

## Strava einrichten (optional)

Der Lauf-Import ist optional – ohne Strava funktioniert alles per manueller Eingabe.

1. Lege unter <https://www.strava.com/settings/api> eine API-Anwendung an.
   - **Authorization Callback Domain:** `fittracker`
2. Starte die App mit deinen Zugangsdaten:

   ```sh
   flutter run \
     --dart-define=STRAVA_CLIENT_ID=DEINE_ID \
     --dart-define=STRAVA_CLIENT_SECRET=DEIN_SECRET
   ```

3. In der App: Tab **Aktivität → Strava → Verbinden**.

**Wichtige Hinweise (Strava-API-Bedingungen, Stand 2026):**
- Seit **01.06.2026** ist für den API-Zugriff (Standard-Tier) ein **kostenpflichtiges
  Strava-Abo** erforderlich.
- Strava-Daten dürfen **nicht in KI-Funktionen** einfließen. Importierte Aktivitäten
  sind mit `source = strava` markiert, damit künftige KI-Features sie ausfiltern können.
- Das `client_secret` darf **nicht** in einer veröffentlichten App ausgeliefert werden.
  Für einen Store-Release gehört der Token-Austausch hinter ein kleines Backend.

---

## Open Food Facts

Nährwerte stammen aus der offenen Datenbank **Open Food Facts** (Open Database License).
Die Daten sind crowdsourced und können unvollständig sein – fehlende Werte lassen sich
manuell ergänzen.

---

## Tests & CI

```sh
flutter analyze
flutter test
```

Die Repository-Tests laufen gegen eine In-Memory-Drift-Datenbank; der Open-Food-Facts-Client
wird mit einem Mock-HTTP-Client getestet. GitHub Actions (`.github/workflows/ci.yml`)
führt bei jedem Push `analyze`, `test` und einen Android-Debug-Build aus.

---

## Roadmap

- [x] **Phase 0** – Gerüst, Navigation, Theme, CI
- [x] **Phase 1** – Datenbank + Körpermetriken + Fortschritts-Charts
- [x] **Phase 2** – Ernährung + Barcode (Open Food Facts)
- [x] **Phase 3** – Training + wiederholbare Pläne + Session-Logger
- [x] **Phase 4** – Läufe (manuell + Strava-Import)
- [ ] **Phase 5** – Feinschliff (App-Icon/Splash, Einheiten-Einstellungen, OFF-Attributions-Screen)
- [ ] Cloud-Sync (Supabase/Firebase) über die vorbereitete Sync-Schicht
- [ ] Eigenes GPS-Lauftracking (`geolocator`) als Strava-Alternative
