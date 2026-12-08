"""Sinh nhà 3D HD-2D cho làng: scenes/hd2d/house_<id>.tscn (kitchen, forge, pantry, market).
Tường/mái là mesh với texture pixel PixelLab trải triplanar đúng 0.036 m/texel; cửa, cửa sổ là quad.
Nhà quay mặt về +Z (phía camera). Kết quả là .tscn tĩnh, chỉnh tiếp trong editor được.
    python -I tools/gen_hd2d_houses.py
"""
import math, os

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "scenes", "hd2d")
TILE = 1.0 / 1.152   # 32px * 0.036
PX = 0.036
TEX = {
    "plaster": "res://assets/world/textures/hd2d/plaster.png",
    "planks": "res://assets/world/textures/hd2d/beam.png",
    "thatch": "res://assets/world/textures/hd2d/thatch.png",
    "stone": "res://assets/world/textures/hd2d/stone.png",
    "brick": "res://assets/world/textures/hd2d/tiles/brick_moss.png",
    "roof_red": "res://assets/world/textures/hd2d/tiles/roof_red.png",
    "roof_slate": "res://assets/world/textures/hd2d/tiles/roof_slate.png",
    "door": "res://assets/world/textures/hd2d/door.png",
    "window": "res://assets/world/textures/hd2d/window.png",
}
HOUSES = {
    # id: rộng, sâu, cao tường, cao mái, tường, mái, ống khói
    "kitchen": dict(W=3.6, D=3.0, HW=2.2, HR=1.6, wall="plaster", roof="thatch", chimney=True),
    "forge": dict(W=3.4, D=2.8, HW=2.1, HR=1.3, wall="brick", roof="roof_slate", chimney=True),
    "pantry": dict(W=3.2, D=2.6, HW=2.0, HR=1.4, wall="planks", roof="thatch", chimney=False),
    "market": dict(W=3.6, D=2.8, HW=2.1, HR=1.4, wall="plaster", roof="roof_red", chimney=False),
}


def tf(X, Y, Z, o):
    return "Transform3D(%.5f, %.5f, %.5f, %.5f, %.5f, %.5f, %.5f, %.5f, %.5f, %.3f, %.3f, %.3f)" % (
        X[0], Y[0], Z[0], X[1], Y[1], Z[1], X[2], Y[2], Z[2], o[0], o[1], o[2])


def norm(v):
    l = math.sqrt(sum(c * c for c in v)); return tuple(c / l for c in v)


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


I = ((1, 0, 0), (0, 1, 0), (0, 0, 1))
SIDE = ((0, 0, -1), (0, 1, 0), (1, 0, 0))


def build(hid, W, D, HW, HR, wall, roof, chimney, OH=0.3):
    used = {wall, roof, "planks", "stone", "door", "window"}
    ext = ['[ext_resource type="Texture2D" path="%s" id="t_%s"]' % (TEX[n], n) for n in sorted(used)]
    mats, meshes = [], []
    nodes = ['[node name="House_%s" type="Node3D"]\nmetadata/footprint = Vector2(%.2f, %.2f)\nmetadata/roof = "%s"' % (hid, W, D, roof)]
    for n in sorted(used - {"door", "window"}):
        mats.append('[sub_resource type="StandardMaterial3D" id="m_%s"]\nalbedo_texture = ExtResource("t_%s")\ntexture_filter = 0\n'
                    'uv1_scale = Vector3(%.4f, %.4f, %.4f)\nuv1_triplanar = true\nuv1_world_triplanar = true\ncull_mode = 2\nroughness = 1.0\n' % (n, n, TILE, TILE, TILE))
    for n in ("door", "window"):
        mats.append('[sub_resource type="StandardMaterial3D" id="m_%s"]\nalbedo_texture = ExtResource("t_%s")\ntexture_filter = 0\n'
                    'transparency = 2\nalpha_scissor_threshold = 0.5\nroughness = 1.0\n' % (n, n))
    # cửa sổ sáng ấm về đêm
    mats.append('[sub_resource type="StandardMaterial3D" id="m_glow"]\nalbedo_color = Color(1, 0.75, 0.4, 1)\nemission_enabled = true\n'
                'emission = Color(1, 0.6, 0.25, 1)\nemission_energy_multiplier = 0.6\n')

    def quad(name, size, mat, t):
        meshes.append('[sub_resource type="QuadMesh" id="q_%s"]\nsize = Vector2(%.3f, %.3f)\nmaterial = SubResource("m_%s")\n' % (name, size[0], size[1], mat))
        nodes.append('[node name="%s" type="MeshInstance3D" parent="."]\ntransform = %s\nmesh = SubResource("q_%s")' % (name, t, name))

    def box(name, size, mat, o):
        meshes.append('[sub_resource type="BoxMesh" id="b_%s"]\nsize = Vector3(%.3f, %.3f, %.3f)\nmaterial = SubResource("m_%s")\n' % (name, size[0], size[1], size[2], mat))
        nodes.append('[node name="%s" type="MeshInstance3D" parent="."]\ntransform = %s\nmesh = SubResource("b_%s")' % (name, tf(*I, o), name))

    box("Foundation", (W + 0.16, 0.3, D + 0.16), "stone", (0, 0.15, 0))
    box("Walls", (W, HW - 0.3, D), wall, (0, 0.3 + (HW - 0.3) / 2, 0))
    if wall != "brick":   # khung gỗ ở góc (nhà gạch thì thôi)
        for i, (x, z) in enumerate([(-W / 2, D / 2), (W / 2, D / 2), (-W / 2, -D / 2), (W / 2, -D / 2)]):
            box("Post%d" % i, (0.18, HW - 0.3, 0.18), "planks", (x, 0.3 + (HW - 0.3) / 2, z))
    box("BeamFront", (W + 0.1, 0.16, 0.16), "planks", (0, HW - 0.05, D / 2))
    box("BeamBack", (W + 0.1, 0.16, 0.16), "planks", (0, HW - 0.05, -D / 2))
    dz, dy = D / 2 + OH, HR + 0.12
    L = math.hypot(dz, dy)
    for name, sgn in (("RoofFront", 1), ("RoofBack", -1)):
        X = (sgn, 0, 0)
        Y = norm((0, dy, -sgn * dz))
        quad(name, (W + 2 * OH, L), roof, tf(X, Y, cross(X, Y), (0, HW - 0.12 + dy / 2, sgn * dz / 2)))
        box(name + "Eave", (W + 2 * OH, 0.1, 0.12), "planks", (0, HW - 0.14, sgn * dz))
    box("Ridge", (W + 2 * OH + 0.1, 0.16, 0.2), "planks", (0, HW - 0.12 + dy + 0.02, 0))
    for name, x in (("GableL", -W / 2), ("GableR", W / 2)):
        meshes.append('[sub_resource type="PrismMesh" id="p_%s"]\nsize = Vector3(%.3f, %.3f, 0.06)\nmaterial = SubResource("m_%s")\n' % (name, D, HR, wall))
        nodes.append('[node name="%s" type="MeshInstance3D" parent="."]\ntransform = %s\nmesh = SubResource("p_%s")' % (
            name, tf(*SIDE, (x, HW + HR / 2 - 0.02, 0)), name))
    zf = D / 2 + 0.02
    door_x = -W * 0.18
    quad("Door", (34 * PX, 44 * PX), "door", tf(*I, (door_x, 0.3 + 22 * PX, zf)))
    win = (21 * PX, 19 * PX)
    # quad sáng ấm nằm ngay sau ô kính (lộ qua phần trong suốt của cửa sổ)
    for name, B, o, back in (("WindowF", I, (W * 0.24, 1.35, zf), (0, 0, -0.01)),
                             ("WindowS", SIDE, (W / 2 + 0.02, 1.35, 0), (-0.01, 0, 0))):
        quad(name + "Glow", (win[0] * 0.8, win[1] * 0.8), "glow", tf(*B, tuple(a + b for a, b in zip(o, back))))
        quad(name, win, "window", tf(*B, o))
    if chimney:
        cx, cz = W / 2 - 0.7, -0.5
        box("Chimney", (0.5, 1.4, 0.5), "stone", (cx, HW + HR * 0.6, cz))
        ext.append('[ext_resource type="PackedScene" path="res://scenes/fx/chimney_smoke.tscn" id="smoke"]')
        nodes.append('[node name="Smoke" parent="." instance=ExtResource("smoke")]\ntransform = %s' % tf(*I, (cx, HW + HR * 0.6 + 0.75, cz)))
    open(os.path.join(OUT, "house_%s.tscn" % hid), "w", encoding="utf-8").write(
        "[gd_scene format=3]\n\n" + "\n".join(ext) + "\n\n" + "\n".join(mats + meshes) + "\n" + "\n\n".join(nodes) + "\n")
    print("house", hid)


for k, v in HOUSES.items():
    build(k, **v)
