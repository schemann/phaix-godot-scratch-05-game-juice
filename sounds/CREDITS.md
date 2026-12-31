# Sounds

The three sounds in this folder are from two packs by Kenney (Kenney Vleugels, www.kenney.nl), both licensed
**Creative Commons Zero (CC0 1.0)**: free for personal and commercial projects, no credit required, given here anyway.

- **RPG Audio**: https://kenney.nl/assets/rpg-audio
- **Impact Sounds** (1.0): https://kenney.nl/assets/impact-sounds
- Licence: https://creativecommons.org/publicdomain/zero/1.0/

Two files are copied unchanged. `knifeSlice.ogg` is cut: the first 0.20 seconds are gone (0.08 of them silent), with a fade in of
5 ms, so the loud part of the swing is over when the hit comes, 0.1 seconds after the swing starts. It is encoded again as Ogg Vorbis (0.40 seconds):

| File here | Pack | File in the pack | Used for |
|---|---|---|---|
| `knifeSlice.ogg` | RPG Audio | `Audio/knifeSlice.ogg` (0.60 seconds) | the swing (node `Swing` in step 9) |
| `impactPunch_medium_000.ogg` | Impact Sounds | `Audio/impactPunch_medium_000.ogg` | the hit (node `Hit` in step 9) |
| `impactPunch_heavy_000.ogg` | Impact Sounds | `Audio/impactPunch_heavy_000.ogg` | the last hit (node `LastHit` in step 9) |
