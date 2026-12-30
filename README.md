# SachiFace 幸

Watch face for the **Garmin Venu 4 45 mm** (454 x 454 screen). Languages: English,
Polish, German, French, Spanish (chosen by the watch language).

Polish version of this file: [README.pl.md](README.pl.md)

## Supported watches

One project, one store listing. The device list is in `manifest.xml`.

| Screen | Resources | Notes |
| --- | --- | --- |
| 454 px AMOLED | `resources/` | base layout |
| 416 px, 390 px AMOLED | `resources-round-416x416/`, `resources-round-390x390/` | scaled images and fonts |
| 260 px MIP (vivoactive 4) | `resources-round-260x260/` | 64 colours; `(:legacy)` code: no touch, no bitmap scaling |

Descent G2, Forerunner 165 / 165 Music / 70 cannot scale these bitmaps (`drawBitmap2`
crashes), so `monkey.jungle` builds them with the `(:flat)` code and `resources-flat-390/`.
They also keep only on/off transparency: `resources-flat-390/` holds copies with soft edges
blended into the background (regenerate them after changing a picture).

`source/Canvas.mc` keeps all drawing in 454 x 454 coordinates. Watches without a sleep
score use the morning Body Battery (goals 60 / 70 / 80 / 80, bad below 40).
Images in the three extra folders are scaled copies of `resources/drawables`: after
changing an image, update the copies too. Download all listed devices in the SDK Manager.

## Using it

| What | How |
|---|---|
| Settings on the watch | watch face menu, pick the customise / settings option for Sachi |
| Settings on the phone | Garmin Connect / Connect IQ. **Only for a store install** (including beta), not for a sideloaded `.prg` |
| Levels screen | press and hold the red button (top right); it closes when the screen goes dark |

## Levels

Levels 0-4 for steps, intensity minutes and sleep. Reaching the goal fills one of
3 parts of the ring; a full ring is a new level. A bad day (steps below half of
the goal, minutes below the goal, sleep score below 60) empties one part. Two bad
days in a row (`BAD_DAYS` in `source/Levels.mc`) take a whole level away. Days
without wearing the watch count as bad for steps and minutes.

## Settings

| Setting | Options |
|---|---|
| Left / right field | nothing, weather, steps, heart rate, calories, active kcal, distance, floors, minutes (week), Body Battery, stress, notifications, battery |
| Clock style | classic, light, heavy, seal, red hours |
| Hour format | 24h, 12h, as the watch |
| Battery | icon and %, bar on the left, off |
| Theme, night from / until | auto, always day, always night; hours 18-23 and 5-9 |
| Temperature | °C, °F, as the watch |
| Date | show / hide |
| Levels | on / off. Off removes the button and the levels screen, and progress neither grows nor drops. Manually set levels still give decorations and gold |
| Steps / minutes / sleep level | Auto (earned; 0 when levels are off) or fixed 0-4, also with levels off |
| Decorations | branch, mountains, lanterns |
| Golden sign | on / off (golden parts of the sign at level 4) |
| Master shine | on / off (shine when all three categories are at 4) |
| Step goal | from levels or from Garmin (always Garmin when levels are off) |
| Active kcal goal | 200-1000 |
| Calorie goal | 1500-3500; set it to match the Garmin app (watch faces cannot read it) |
| Moving icons | on / off |
| Animations | hourly painting and goal animations (separate) |
| Reset progress | deletes level progress (asks first) |

The right arc shows the progress of the **right field** if it has a goal (steps,
active kcal, floors, minutes) or a scale (Body Battery, battery).

A fixed level changes the look and the goals. Earned progress is kept and comes
back after choosing "Auto".

## Files

| File | What you change there |
|---|---|
| `source/Settings.mc` | list of settings and their meaning |
| `source/SettingsMenu.mc` | on-watch menu |
| `resources/settings/properties.xml` | initial values |
| `resources/settings/settings.xml` | phone settings |
| `resources*/strings/language.xml` | all texts, one file per language |
| `source/Data.mc` | side field data |
| `source/Icons.mc` | side field icons and their animations |
| `source/Clock.mc` | clock styles |
| `source/Levels.mc` | thresholds `STEPS`, `MINUTES`, `SLEEP`; category colours `tint` |
| `source/Events.mc` | achievement animations |
| `source/SachiView.mc` | screen layout |
| `source/Garden.mc` | decorations, gold, shine |
| `tools/make_fonts.py` | fonts and text length check |

Red is `0xC41E1E`, the light background `0xF7F2E8`.

## Adding a language (example: Italian, `ita`)

1. Copy the folder `resources-deu` to `resources-ita`.
2. Translate the texts in `resources-ita/strings/language.xml` (keep the `id`s).
3. Add `<iq:language>ita</iq:language>` to `manifest.xml`.
4. In the project folder run `pip install pillow`, then `python tools/make_fonts.py`.
   It adds the new letters and lists texts that are too long.
5. Build and check in the simulator.

Language codes must match Connect IQ. The font (Crimson Text) covers the Latin
alphabet. Chinese, Japanese or Arabic need another font and more work.

## Testing in the simulator

- Language: **Settings > Language**.
- Settings: **File > Edit Persistent Storage > Edit Application.Properties data**,
  or **Settings > Trigger App Settings**.
- Animations: set `TEST` in `source/Events.mc` to `"L"`, `"K"`, `"F"`, `"C"`, `"W"`,
  `"T"` or `"M"`. **Set it back to `""` before installing on the watch.**

## Publishing

- The layout is made for `venu445mm` only. Other watches need new positions and
  bitmaps.
- Test a Connect IQ Store beta first (use a separate app id). It is the only way
  to try the phone settings. Keep your developer key safe.
- Fonts are open licensed (Crimson Text: `tools/fonts/OFL.txt`; Poppins, Anton,
  Noto: SIL OFL).
- Level progress is stored on the watch and is lost when the face is uninstalled.
