# PIGEON PANIC – Setup og export

## 1. Step-by-step i Godot (max 12 klik)

1. **Åbn projektet**  
   Godot 4.x → Import → vælg mappen `poc-steam-game` (eller åbn `project.godot`).

2. **Tjek main scene**  
   Project → Project Settings → Application → Run → Main Scene skal være `res://Main.tscn`. (Er allerede sat.)

3. **Input (valgfrit)**  
   Input-actions (move_left, move_right, start_restart, pause, quit) sættes automatisk i kode ved start. Du behøver ikke gøre noget i Project → Project Settings → Input Map.

4. **Physics layers (valgfrit)**  
   Project → Project Settings → Layer Names → 2D Physics: Layer 1 = "pigeon", Layer 2 = "obstacles". (Er allerede sat i project.godot.)

5. **Kør spillet**  
   Tryk F5 eller Play. Start med Enter, flyt duen med A/D eller piletaster, P = pause, Esc = afslut.

6. **Eksport-presets**  
   Project → Export → Add… → vælg Windows Desktop / macOS / Linux/X11 (se export-guide nedenfor).

Resten af funktionaliteten (scener, scripts, UI) er allerede på plads; du behøver ikke oprette noder manuelt medmindre du vil ændre noget.

### Hvis Godot 4.6 siger "konverter" og det fejler

Projektet er opdateret til at åbne i Godot 4.6 uden konvertering:

- **Scener** bruger ikke længere `load_steps` (fjernet, som i 4.6).
- **project.godot** er forenklet (ingen `config/features`, ingen `[animation]`-sektion), så den bør parse korrekt.

**Sådan åbner du projektet:**

1. I Godot Project Manager: klik **Import** → vælg mappen **poc-steam-game** (den der indeholder `project.godot`) → **Import & Edit**. Vælg ikke "Create New".
2. Hvis Godot alligevel tilbyder at konvertere til 4.6: vælg **Convert** og sørg for, at mappen ikke er skrivebeskytvet. Hvis det fejler, prøv at åbne projektet ved at dobbeltklikke på **project.godot** i filudforskeren (hvis din OS åbner det i Godot).
3. Hvis konverteringen crasher eller fejler: luk Godot, genåbn, og vælg projektet fra listen (hvis det nu står der) i stedet for Import. Nogle gange skriver Godot allerede opdateret `project.godot` ved første åbning, så anden gang kræves ingen konvertering.

**"Can't open file 'Main.tscn'"**  
Godot finder ikke hovedscenen. Gør sådan her:
- **Projektrod** må være mappen der indeholder både `project.godot` og mappen `res`. Åbn altså mappen **poc-steam-game** (hvor `project.godot` og `res/` ligger), ikke en undermappe.
- Slet Godots cache: luk Godot, slet mappen **.godot** inde i projektmappen (poc-steam-game/.godot), åbn projektet igen via **Import** → vælg mappen **poc-steam-game**.
- Tjek at der findes filen **res/Main.tscn**. I Project Settings → Application → Run skal "Main Scene" være **res://Main.tscn** (med præcis den sti).

Hvis du får en konkret fejlbesked, kan du søge på den i [Godot-dokumentationen](https://docs.godotengine.org/) eller i [Godot Engine GitHub Issues](https://github.com/godotengine/godot/issues).

---

## 2. Fil-for-fil reference

### res://Main.tscn (node-træ + signaler)

- **Main** (Node2D) – script: `main.gd`
  - **PigeonSpawn** (Marker2D) – position (320, 400)
  - **ObstacleContainer** (Node2D) – alle obstacles spawnes her
  - **UI** (CanvasLayer) – instance af `UI.tscn`
  - **SpawnTimer** (Timer) – wait_time 1.8, one_shot false, autostart false

**Signaler fra Main (main.gd):**  
`game_started`, `game_over(score, highscore)`, `score_updated(score, highscore)`, `pause_changed(paused)`.  
Forbundet til UI i kode: `score_updated` → `ui.set_score`, `game_over` → `ui.show_game_over`, `pause_changed` → `ui.set_pause_visible`.  
`game_started` bruges ved at kalde `ui.start_game(highscore)` direkte i `_start_game()`.

---

### res://scenes/Pigeon.tscn

- **Pigeon** (Area2D) – script: `pigeon.gd`  
  - collision_layer = 1, collision_mask = 2  
  - **CollisionShape2D** – RectangleShape2D, size (32, 24), position (0, 2)

Pigeon instantieres fra Main ved game start og placeres på `PigeonSpawn.position`.  
Signaler: `hit`, `near_miss`. Main forbinder: `pigeon.hit` → `_on_pigeon_hit`, `pigeon.near_miss` → `_on_pigeon_near_miss` (kalder `ui.spawn_feather_particles()`).

---

### res://scenes/Obstacle.tscn

- **Obstacle** (Area2D) – script: `obstacle.gd`  
  - collision_layer = 2, collision_mask = 1  
  - **CollisionShape2D** – RectangleShape2D, size (40, 50)

Obstacles instantieres fra Main i `_spawn_obstacle()` og tilføjes til `ObstacleContainer`. Type (car/cyclist/statue) og udseende vælges i script; alt tegnes i `_draw()`.

---

### res://scenes/UI.tscn

- **UI** (CanvasLayer) – script: `ui.gd`
  - **StartScreen** (Control) – Title, Subtitle, HighscoreLabel
  - **HUD** (Control) – ScoreLabel, HighscoreLabel, PauseLabel
  - **GameOverScreen** (Control) – GameOverLabel, ScoreLabel, HighscoreLabel, RestartLabel
  - **FeatherContainer** (Node2D) – feather-partikler spawnes her

UI styres via `show_start_screen`, `start_game`, `set_score`, `set_pause_visible`, `show_game_over`, `spawn_feather_particles`.

---

### res://scripts/main.gd

Fuld kode er i filen. Ansvar: input-actions, highscore load/save, game loop (score = overlevelsestid), difficulty hver 15. sekund, spawn med safe zone (ikke direkte over duen), by-silhouet i `_draw()`, forbindelse til Pigeon og UI.

---

### res://scripts/pigeon.gd

Fuld kode er i filen. Ansvar: horisontal bevægelse (A/D, piletaster), tegner trekant + “COO!”, `hit`/`near_miss`, collision layer 1 / mask 2.

---

### res://scripts/obstacle.gd

Fuld kode er i filen. Ansvar: falder med `fall_speed`, tegner bil/cyklist/statue, near-miss check og kald til `pigeon.check_near_miss()`.

---

### res://scripts/ui.gd

Fuld kode er i filen. Ansvar: start-skærm, HUD, pause-tekst, game over-skærm, spawn af feather-partikler fra `FeatherParticle.tscn`.

---

### res://scripts/feather_particle.gd + res://scenes/FeatherParticle.tscn

Lille partikel der vises ved near miss, falder og forsvinder efter `lifetime`.

---

## 3. Export til Windows, macOS og Linux

### Forudsætninger

- Godot 4.x (fx 4.2 eller 4.3) med export templates installeret.  
  Editor → Manage Export Templates / Download and Install.

### Windows

1. Project → Export → Add… → **Windows Desktop**.
2. **Executable:** `PigeonPanic.exe` (eller andet navn).
3. **Application → Icon:** (valgfrit) tilføj en .ico.
4. **Architecture:** x86_64 (anbefalet).
5. **Embed PCK:** slå til (én .exe med indhold).
6. Export → Export Project → vælg mappe og filnavn.

Sikre standardindstillinger: ingen ekstra moduler nødvendigt; “Embed PCK” til for at kunne uploade til Steam som én .exe + evt. .pck.

### macOS

1. Project → Export → Add… → **macOS**.
2. **Application → Icon:** (valgfrit) .icns.
3. **Architecture:** arm64 (M1/M2) og/eller x86_64.
4. **Application → Identifier:** fx `com.yourname.pigeonpanic`.
5. Export → Export Project → vælg mappe.  
   Output er en .app (eller .zip af .app).

Bemærk: Distribution uden for App Store kræver typisk “Sign to Run Locally” eller notarization; til Steam bruges ofte .zip af .app.

### Linux

1. Project → Export → Add… → **Linux/X11**.
2. **Executable:** `PigeonPanic.x86_64` (eller uden arkitektur i navnet).
3. **Architecture:** x86_64 (evt. arm64 hvis du understøtter det).
4. Export → Export Project → vælg mappe.

Sikre standardindstillinger: X11 er standard; Wayland kan kræve ekstra test. Til Steam uploades ofte den færdige executable (.x86_64) + .pck hvis ikke embedded.

### Fælles

- **One-shot deploy til Steam:**  
  Brug samme mappestruktur som Steamworks siger (fx `game/` med .exe/.app/.x86_64 + .pck eller embedded).  
- **Highscore:**  
  Gemmes i `user://highscore.save` (per platform/user data-mappe), så den følger med den installerede build.

---

Projektstruktur:

```
poc-steam-game/
├── project.godot
├── res/
│   ├── Main.tscn
│   ├── scenes/
│   │   ├── Pigeon.tscn
│   │   ├── Obstacle.tscn
│   │   ├── UI.tscn
│   │   └── FeatherParticle.tscn
│   └── scripts/
│       ├── main.gd
│       ├── pigeon.gd
│       ├── obstacle.gd
│       ├── ui.gd
│       └── feather_particle.gd
└── SETUP_AND_EXPORT.md
```
