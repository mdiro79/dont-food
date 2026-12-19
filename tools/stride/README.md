# Crepsley gait comparison

The supplied 1280×720, 24 Hz green-screen take has 96 picture frames. In profile, the widest boot separation recurs around frames 4, 22, 40, 58 and 77. A 36-frame stride gives 80 steps/min. At 1.35 m per stride this works out to 0.90 m/s. Simulation advances phase from measured travel.

Run from the Godot project root with Godot 4.7, Python 3, numpy, Pillow, ModernGL, EGL, DejaVu Sans and FFmpeg. Use a private scratch directory for the take and outputs. The current analyzer expects this framing, green background and 24 Hz input.

    python3 tools/stride/track.py /path/to/take.mp4
    POSE_PATH=/tmp/pose godot --headless -s tests/stride_capture.gd
    python3 tools/stride/render.py /tmp/pose
    python3 tools/stride/compare.py /tmp/pose
    python3 tools/stride/review.py /tmp/pose

The capture warms the tail filters for two strides, then exports all 22 rest-relative transforms. The EGL viewer skins the GLB with those Godot matrices using simple studio lighting. It does not reproduce game lighting or Godot mesh compression. The standalone clip repeats one stride three times. The review uses separate phase offsets (front 23 and side 22) estimated from this take. Recheck offsets printed by compare.py before reusing the review for other takes.

The analyzer centers each torso horizontally, searches the 36 possible phase shifts per view and computes aggregate silhouette intersection over union across all frames. Horizontal travel is excluded. Rows are grouped into head, upper body, hands/waist, coat/thighs and lower legs. Regions can overlap anatomy. This cannot measure joint rotations, expression, cloth physics or foot sliding directly. Use tests/larten.gd for planted ankle motion and tests/wardrobe.gd for skinning.

| Pass | Front IoU | Side IoU |
| --- | ---: | ---: |
| Initial relaxed rig with legacy gait sampled by phase | 63.9% | 66.5% |
| Corrected coat weights and first leg solve | 74.8% | 66.3% |
| Shorter stride and neck balance | 76.5% | 73.2% |
| Toe roll and clearance | 74.7% | 75.6% |
| Shoulder counterrotation | 78.4% | 75.4% |
| Final lateral foot stabilization | 78.1% | 75.5% |

The final pass favors stable planted feet over peak overlap. Largest remaining error is in the profile boot region (62.6% IoU). Coat panels have independent lag filters. Fingers, hair and facial expression remain part of the static mesh during walking.

## Regional review

Capture the old revision first with output stem /tmp/before and the new revision as /tmp/pose. Preserve both .npy files. Use the same input take and camera.

    python3 tools/stride/regions.py /tmp/before /tmp/pose
    python3 tools/stride/panels.py /tmp/before /tmp/pose /tmp/Sections

The 34 sheets are local outputs containing source frames. Each has four sampled rows. All 96 frames contribute to scores.csv. Measurements use fixed offsets of 23 and 22 so the phase cannot be refit separately for each joint. The combined silhouette scan instead allows a new phase per view. For the revised model it finds 24 and 22 with overlap of 79.63% and 75.64%. A fixed crop can contain other parts. RGB error is mean absolute difference per channel on common foreground pixels in the simple preview, not a measure of texture resolution. The preview shares the palette function with the game. It does not evaluate the in-engine normal and roughness lighting.

The phase-locked hand window gained 17.4 percentage points head-on. Side heel and toe overlap increased 0.9 points. Front shoulder and knee windows lost 1.6 and 1.8 points. See regional_scores.csv for all tradeoffs.
