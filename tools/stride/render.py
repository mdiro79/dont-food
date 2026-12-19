"""Render Godot bone deltas against original GLB in a fixed orthographic studio."""

import numpy as np, moderngl as gl, struct, io, json, sys
from PIL import Image

b = open("actors/crepsley/Crepsley.glb", "rb").read()
n = struct.unpack_from("<I", b, 12)[0]
g = json.loads(b[20 : 20 + n])


def view(i):
    v = g["bufferViews"][i]
    s = n + 28 + v.get("byteOffset", 0)
    return b[s : s + v["byteLength"]]


def data(i):
    a = g["accessors"][i]
    return np.frombuffer(
        view(a["bufferView"]),
        {5126: "f4", 5125: "u4", 5123: "u2", 5121: "u1"}[a["componentType"]],
    ).reshape(a["count"], -1)


names = [g["nodes"][i]["name"] for i in g["skins"][0]["joints"]]
ctx = gl.create_standalone_context(backend="egl")
prog = ctx.program(
    vertex_shader="""#version 330
uniform mat4 bones[22];uniform int side;
in vec3 pos,nor;in vec2 uv;in vec4 ids,w;
out vec2 tex;out float light;
void main(){
 mat4 m=mat4(0);
 for(int i=0;i<4;i++)m+=bones[int(ids[i])]*w[i];
 vec3 p=mat3(m)*pos+m[3].xyz*1.46;
 vec3 N=normalize(mat3(m)*nor);
 light=.76+.40*max(0.,dot(N,normalize(vec3(-.6,.8,.7))))+.09*N.y;
 if(side==1)p=vec3(p.z,p.y,-p.x);
 gl_Position=vec4(p.x*1.1,(p.y-.94)*.978,-p.z,1);
 tex=uv;
}""",
    fragment_shader="""#version 330
uniform sampler2D skin;in float light;in vec2 tex;out vec4 color;
uniform bool portrait;
"""
    + open("actors/crepsley/palette.gdshaderinc").read()
    + """
void main(){color=vec4(tailored_color(texture(skin,tex).rgb,portrait)*light,1);}
""",
)
parts = []
for mesh in g["meshes"]:
    p = mesh["primitives"][0]
    a = p["attributes"]
    v = np.hstack(
        [
            data(a[k])
            for k in ["POSITION", "NORMAL", "TEXCOORD_0", "JOINTS_0", "WEIGHTS_0"]
        ]
    ).astype("f4")
    vao = ctx.vertex_array(
        prog,
        [(ctx.buffer(v.tobytes()), "3f 3f 2f 4f 4f", "pos", "nor", "uv", "ids", "w")],
        ctx.buffer(data(p["indices"]).astype("u4").tobytes()),
    )
    i = g["materials"][p["material"]]["pbrMetallicRoughness"]["baseColorTexture"][
        "index"
    ]
    im = Image.open(
        io.BytesIO(view(g["images"][g["textures"][i]["source"]]["bufferView"]))
    ).convert("RGB")
    t = ctx.texture(im.size, 3, im.tobytes())
    t.build_mipmaps()
    parts.append((vao, t))
fbo = ctx.simple_framebuffer((1280, 720))
fbo.use()
ctx.enable(gl.DEPTH_TEST)
out = []
for row in open(sys.argv[1]):
    pose = json.loads(row)
    prog["bones"].write(np.array([pose[k] for k in names], "f4").tobytes())
    fbo.clear(0.32, 0.65, 0.36)
    for side in range(2):
        ctx.viewport = (side * 640, 0, 640, 720)
        prog["side"] = side
        for index, (vao, t) in enumerate(parts):
            prog["portrait"] = bool(index)
            t.use()
            vao.render()
    out.append(np.frombuffer(fbo.read(), np.uint8).reshape(720, 1280, 3)[::-1])
np.save(sys.argv[1], out)
