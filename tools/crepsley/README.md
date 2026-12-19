# Crepsley motion reference

From a scratch directory with crepsley_sources/Body.glb and crepsley_sources/Head.glb, set T to the absolute path of this tools/crepsley directory. Use Blender 4.3.2.

    mkdir -p Hero
    blender -b -P "$T/studio.py"
    blender -b Hero/Master.blend -P "$T/reduce.py"
    blender -b Hero/Base.blend -P "$T/rig.py"
    blender -b Hero/Crepsley.blend -P "$T/shots.py"
    blender -b Hero/Master.blend -P "$T/reference.py"

The orthographic cameras share framing, ground and lighting. Keep the two views separate for video generation. The original UVs and embedded normal textures are retained. The reduced mesh uses automatic decimation. Body, jaw and two coat panels use provisional spatial weights. There are no facial expressions or motion clips. The existing player expects a T stance, so this relaxed stance is imported separately pending motion reference and deformation review.

Run from the Godot project after import with `godot --headless -s tests/crepsley_import.gd`.

## Editable sections

After rig.py, run from the scratch directory:

    blender -b Hero/Crepsley.blend -P "$T/sections.py"
    blender -b Hero/Crepsley-Parts.blend -P "$T/catalog.py"

Crepsley-Parts.blend contains 32 individually selectable sections sharing Biped. The catalog spaces and scales the pieces for inspection without saving the layout. Surface boundaries follow rest coordinates and atlas color estimates. These open triangle groups are editing aids. They are not watertight interchangeable garments. Rebuild the joined runtime asset with rig.py to keep two skinned surfaces. The palette and PBR adjustments live in the Godot shader.
