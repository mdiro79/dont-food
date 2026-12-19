"""Non-destructive editable sections of the rigged Blender master. Coordinates in local rest space."""

import bpy as b, numpy as np
from collections import defaultdict

O = b.ops
O.object.select_all(action="DESELECT")
count = 0
for obj in [b.data.objects["Face"], b.data.objects["Body"]]:
    mesh = obj.data
    coords = np.array([v.co[:] for v in mesh.vertices])
    faces = np.array([p.vertices[:] for p in mesh.polygons])
    X, Y, Z = coords[faces].mean(1).T
    # Sample source atlas to separate swept hair from skin and trim from coat.
    uv = np.empty(len(mesh.loops) * 2, "f")
    mesh.uv_layers.active.data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 3, 2).mean(1)
    mat = mesh.materials[0]
    tex = next(
        node.image
        for node in mat.node_tree.nodes
        if node.type == "TEX_IMAGE" and node.image.colorspace_settings.name == "sRGB"
    )
    pixels = np.empty(len(tex.pixels), "f")
    tex.pixels.foreach_get(pixels)
    w, h = tex.size
    r, g, blue = pixels.reshape(h, w, 4)[
        (uv[:, 1] * h).astype(int) % h, (uv[:, 0] * w).astype(int) % w, :3
    ].T
    del pixels
    labels = defaultdict(list)
    for i, (x, y, z) in enumerate(zip(abs(X), Y, Z)):
        suffix = ".L" if X[i] > 0 else ".R"
        if obj.name == "Face":
            label = "Neck" if z < 1.114 else "Face"
            if z > 1.244 or (
                z > 1.14
                and (
                    y > 0.006
                    or (
                        blue[i] < 0.46 * r[i]
                        and g[i] < 0.61 * r[i]
                        and (z > 1.222 or x > 0.051)
                    )
                )
            ):
                label = "Hair"
        elif z > 0.54 and x > np.interp(
            z,
            [0.55, 0.70, 0.80, 0.85, 0.9, 0.98, 1.04],
            [0.196, 0.177, 0.125, 0.116, 0.116, 0.124, 0.135],
        ):
            label = (
                "Shoulder"
                if z > 0.96
                else (
                    "UpperArm"
                    if z > 0.84
                    else "Forearm" if z > 0.75 else "Cuff" if z > 0.68 else "Hand"
                )
            ) + suffix
        elif z > 1.055:
            label = "Collar"
        elif z > 0.79:
            label = "Waistcoat" if y < -0.03 and x < 0.059 else "Jacket"
        elif 0.44 < z < 0.72 and (y > 0.065 or (x > 0.115 and z > 0.55)):
            label = "Coattail" + suffix
        elif z > 0.65:
            label = "Belt" if abs(z - 0.755) < 0.02 and y < -0.02 else "Pelvis"
        else:
            label = (
                "Thigh"
                if z > 0.38
                else (
                    "Knee"
                    if z > 0.308
                    else (
                        "BootCuff"
                        if z > 0.247
                        else (
                            "Shin"
                            if z > 0.095
                            else "Toe" if y < -0.055 else "AnkleHeel"
                        )
                    )
                )
            ) + suffix
        labels[label].append(i)
    for j, (label, indices) in enumerate(labels.items()):
        if j:
            mesh.materials.append(mat)
        for i in indices:
            mesh.polygons[i].material_index = j
    obj.select_set(True)
    b.context.view_layer.objects.active = obj
    O.object.mode_set(mode="EDIT")
    O.mesh.select_all(action="SELECT")
    O.mesh.separate(type="MATERIAL")
    O.object.mode_set(mode="OBJECT")
    O.object.mode_set(mode="EDIT")
    O.mesh.select_all(action="SELECT")
    O.mesh.delete_loose(use_verts=True, use_edges=True, use_faces=False)
    O.object.mode_set(mode="OBJECT")
    for piece in list(b.context.selected_objects):
        key = piece.data.polygons[0].material_index
        # Blender may collapse slots during separation. Identify by face count.
        hits = [k for k, v in labels.items() if len(v) == len(piece.data.polygons)]
        assert len(hits) == 1, (hits, len(piece.data.polygons))
        piece.name = "Part_" + hits[0]
        piece.data.name = piece.name
        assert piece.find_armature()
        count += len(piece.data.polygons)
        print(piece.name, len(piece.data.polygons))
    O.object.select_all(action="DESELECT")
assert count == 181445, count
O.wm.save_as_mainfile(filepath=b.path.abspath("//Crepsley-Parts.blend"), compress=True)
