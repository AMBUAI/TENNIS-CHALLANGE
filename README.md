# Tennis Challenge — Godot 4 Project

A polished, semi-pixelated 2D mobile landscape arcade tennis battle game built for Godot 4.

## How to Open & Run

1. Open **Godot 4.3+** (or any Godot 4.x with `config_version=5`).
2. Click **Import** and select `project.godot` in this folder.
3. Press **F5** (Play) to launch from the Startup/Loading screen into **Tennis Challenge**.
   - Touch controls work natively on mobile and via mouse emulation (`emulate_touch_from_mouse=true`) on desktop.
   - Keyboard fallback (`WASD`/Arrow keys + `Space`) is also supported for quick desktop testing, while the primary interface is designed for mobile landscape touch.

## Controls (Mobile Landscape)

- **Virtual Joystick (Bottom-Left)**: Move your tennis-ball launcher unit around your half of the court and steer your shot aim.
- **THROW Button (Bottom-Right of Court)**: Launch the currently selected ball when ready.
- **Right-Side Scrollable Ball Bar**: Scroll and tap any unlocked ball type:
  - **Standard Ball** (Starter)
  - **1. Curve Ball** — Unlock: Dodge 1 incoming ball (5% score chance)
  - **2. Slow Ball** — Unlock: Dodge 1 incoming ball (5% score chance)
  - **3. Fast Ball** — Unlock: Dodge 2 balls simultaneously (10% score chance)
  - **4. Split Ball** — Unlock: Dodge 2 balls simultaneously (10% score chance)
  - **5. Ghost Ball** — Unlock: Dodge 2 balls simultaneously (10% score chance)
  - **6. Thunder Ball** — Unlock: Dodge 3 balls simultaneously (25% score chance, 50% AI tracking limit)
  - **7. The Ripper** — Unlock: Dodge 5 balls simultaneously (80% score chance, 20% guaranteed 5-HP smash counter)

## Running Acceptance Tests

Open `scenes/tests/AcceptanceTestRunner.tscn` in Godot and press **F6** (Run Current Scene), or run headless:
```bash
godot --headless --path . res://scenes/tests/AcceptanceTestRunner.tscn
```
