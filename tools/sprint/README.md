# Larten sprint

The runtime loads actors/crepsley/Sprint.tres. No capture tools or network access are needed to play. The player motor advances the capsule and the local animation moves the pelvis relative to it. Sprint shares left contact phase zero with walking. A 21-frame cycle at 24 fps travels 3.675 game units at speed 4.2. The 84 local samples use loop interpolation without a repeated final hold.

## Rebuild

Run from the Godot project root with Godot 4.7.2, Python 3.12, NumPy 1.26.4, SciPy 1.17.1, MediaPipe 0.10.21 and OpenCV contrib 4.11.0.86. Supply the original paired profile and frontal clip 141219992_1797659016447880.mp4 privately. Intermediate data should stay outside the game.

    python tools/sprint/track.py /path/to/clip.mp4 /tmp/track.npy
    python tools/sprint/solve.py /tmp/track.npy /tmp/run.json
    godot --headless -s tools/sprint/bake.gd -- /tmp/run.json
    godot --headless -s tests/sprint.gd
    godot --headless -s tests/larten.gd

The solver uses the median of zero-based frames 8–28, 29–49 and 50–70. Half-frame alignment places the first left contact at 8.5. The late cut is excluded. Boot pitch and clearance were fitted to silhouettes. During swing the closest observed ankle corrects the trajectory. The stance solver rolls from heel to toe, with about 6.25 frames of contact per foot. The far arm uses a half-cycle offset where obscured. This is a fitted loop. The original source includes asymmetries and a different coat silhouette. Individual finger movement and cloth simulation are outside this clip. The rig, mesh, motion speed, controls and existing walk asset are unchanged.
