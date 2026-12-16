---
name: character-locomotion
description: Inspect Blender rigs and tune Godot AnimationTree locomotion, gait transitions and foot contact. حرکت و انیمیشن شخصیت
---

# character-locomotion

1. Inspect source action names, scale, facing axis, rest pose and skeleton root on a working copy. Record FPS and left and right foot contacts. Never overwrite the source rig.
2. For in-place motion measure stride distance and cycle seconds. Nominal speed equals stride divided by period. Scale playback by measured horizontal speed over nominal speed, guarding zero. For root motion consume root displacement exactly once instead.
3. Export a test GLB with skin and clips, reimport in a clean scene and compare silhouette, boot contact and loop boundary. Check the first and last sample for a duplicated hold.
4. Blend idle, walk and run using measured motion. Record planted foot drift in world units on flat ground, slope and stop. Test AI handoff during a stride. Report measurements and missing clips.
