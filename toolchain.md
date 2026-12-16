# Ember Crossing • Godot 4.7.2.stable.official.ed1daf0bf
GDScript, GL Compatibility, matching 4.7.2.stable release templates. From a clean checkout run:

```sh
godot --headless --import
godot --headless -s tests/smoke.gd
TEST_HZ=30 godot --headless --fixed-fps 30 -s tests/route.gd
TEST_HZ=60 godot --headless --fixed-fps 60 -s tests/route.gd
mkdir -p ../build
godot --headless --export-release Linux ../build/Ember.x86_64
godot --headless --export-release 'Windows Desktop' ../build/Ember.exe
```

Open project.godot and press F5 or run godot from the root. Keep Ember.pck next to Ember.exe.
