# Print Cost Calculator

A cross-platform [Flutter](https://flutter.dev) app that reads an **STL** or **gcode** file and
estimates what it costs to 3D print — accounting for **material, electricity, machine wear, and labor +
margin**. Runs on Windows, Android, and the web from a single codebase.

**Live demo:** https://computergeek1507.github.io/print_cost_calc/

---

## Screenshots

STL is **estimated** from geometry; gcode is **measured** from the slicer's own figures:

| STL loaded — estimated | gcode loaded — measured |
|---|---|
| ![App with an STL loaded](docs/screenshot-app.png) | ![App with a gcode loaded](docs/screenshot-gcode.png) |

| Cost breakdown | Printer presets | Rate settings |
|---|---|---|
| ![Itemized cost breakdown](docs/screenshot-breakdown.png) | ![Printer presets in Settings](docs/screenshot-settings.png) | ![Rate & markup settings](docs/screenshot-rates.png) |

---

## Features

- **Reads STL and gcode**
  - **gcode** → uses the slicer's real figures: filament used (`[mm]`/`[cm³]`/`[g]`, Cura meters) and the
    estimated print time (`;TIME:`, PrusaSlicer `1h 5m 20s`). Falls back to summing extrusion moves
    (honoring `M82`/`M83`/`G92`) when comments are absent.
  - **STL** → computes mesh volume directly (signed-tetrahedron sum), scales it by a configurable
    solidity/infill factor for material, and estimates print time from volumetric flow rate.
- **Itemized cost breakdown** — material, electricity, machine wear/depreciation, labor, and margin, with
  a running subtotal and grand total in your chosen currency symbol.
- **Interactive 3D preview** — a dependency-free software renderer (drag to orbit, scroll/pinch to
  zoom), no native 3D engine or WebView. STL shows the shaded mesh; gcode shows the extruded toolpath
  coloured by layer height.
- **Editable profiles**, persisted locally:
  - **Materials** — PLA, PETG, ABS, TPU seeded by default (density, spool price/weight, diameter).
  - **Printers** — Generic FDM plus presets for Prusa MK3S+, MK4S, MINI+, XL, CORE One, CORE One L, and
    Snapmaker U1 (avg power, price, lifetime hours, maintenance, flow rate).
  - **Rates** — electricity (per kWh), labor (per hour), waste %, margin %, STL solidity %, and print
    efficiency %.
- **Clear "measured vs estimated" labeling** — STL-derived material/time and any volume-based time
  estimate are badged so the numbers are never mistaken for slicer-accurate values.

## How the estimates work

| Component   | Formula |
|-------------|---------|
| Material    | `mass × (1 + waste%) × spoolPrice / spoolWeight` |
| Electricity | `(power_W / 1000) × printTime_h × rate_per_kWh` |
| Machine     | `(purchasePrice / lifetimeHours + maintenancePerHour) × printTime_h` |
| Labor       | `laborRate × laborHours` |
| Total       | `subtotal + subtotal × margin%` |

**Time estimation (STL, or gcode without a time comment).** Material volume is divided by an *effective*
volumetric flow rate — the printer's peak flow scaled by a **print-efficiency %** (default 40%). Real
prints run well below peak flow because of travel moves, acceleration, and slower perimeter passes, so
the raw peak rate badly underestimates time. Tune **Settings → Print efficiency** if your prints read
high or low (detailed parts with lots of travel ≈ 25–30%; bulky solid prints ≈ 50–60%).

> STL material and time figures are deliberately approximate — there's no slicing engine embedded. For
> exact costs, feed the app the sliced **gcode**.

## Getting started

Requires the [Flutter SDK](https://docs.flutter.dev/get-started/install) (3.44+).

```bash
flutter pub get

# Desktop
flutter run -d windows

# Web (local)
flutter run -d chrome

# Android
flutter run -d <device>
```

Open a model directly from the command line (also works as a file association / "open with"):

```bash
print_cost_calc.exe path\to\model.stl
```

Try it with the bundled samples:

```bash
print_cost_calc.exe examples\cube_30mm.stl     # STL — estimated
print_cost_calc.exe examples\sample_vase.gcode  # gcode — measured + toolpath preview
```

### Build

```bash
flutter build windows --release
flutter build apk --release
flutter build web --release --base-href /print_cost_calc/
```

### Test

```bash
flutter test      # gcode parser, STL parser, cost calculator
flutter analyze
```

## Project structure

```
lib/
  models/        material/printer/rate profiles, print estimate, cost breakdown, mesh
  services/      gcode_parser, stl_parser, cost_calculator, settings_store, flow_util
  ui/            home_page, settings_page, widgets/ (mesh_viewer, breakdown, summary)
test/            parser + calculator unit tests
examples/        sample STL and gcode for trying the app
```

## Deployment

Pushing to `main` triggers `.github/workflows/deploy.yml`, which builds the web app and publishes it to
**GitHub Pages**. Enable it once under **Settings → Pages → Build and deployment → Source: GitHub Actions**.

## License

MIT
