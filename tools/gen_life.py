"""Sinh cảnh sự sống (toàn node Godot, kéo thả / chỉnh tiếp trong editor được):
  scenes/life/pond.tscn       hồ: nước HD-2D, cá bơi dưới nước (Path3D + AnimationPlayer), lá sen, ếch nhảy xuống nước
                              (splash GPUParticles3D + gợn sóng), chuồn chuồn, vịt + vịt con, rùa trên đá, sậy/hoa đung đưa.
  scenes/life/season_fx.tscn  theo mùa: lá rơi (thu), cánh hoa (xuân), bướm (xuân/hè), bụi nắng (ngày), sương mù sát đất (FogVolume).
Hình đều từ PixelLab (assets/world/life). python -I tools/gen_life.py
"""
import math, os

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "scenes", "life")
os.makedirs(OUT, exist_ok=True)
PX = 0.036
LIFE = "res://assets/world/life/%s.png"


class Scene:
    def __init__(self):
        self.ext, self.sub, self.nodes, self._ids = [], [], [], set()

    def tex(self, name, path=None):
        rid = "t_" + name
        if rid not in self._ids:
            self._ids.add(rid)
            self.ext.append('[ext_resource type="Texture2D" path="%s" id="%s"]' % (path or LIFE % name, rid))
        return 'ExtResource("%s")' % rid

    def res(self, typ, path, rid):
        if rid not in self._ids:
            self._ids.add(rid)
            self.ext.append('[ext_resource type="%s" path="%s" id="%s"]' % (typ, path, rid))
        return 'ExtResource("%s")' % rid

    def add_sub(self, typ, rid, body):
        self.sub.append('[sub_resource type="%s" id="%s"]\n%s\n' % (typ, rid, body.strip()))
        return 'SubResource("%s")' % rid

    def node(self, name, typ, parent=".", body="", instance=None):
        head = '[node name="%s"' % name
        if typ:
            head += ' type="%s"' % typ
        if parent is not None:
            head += ' parent="%s"' % parent
        if instance:
            head += ' instance=%s' % instance
        self.nodes.append(head + "]\n" + body.strip())

    def save(self, fn):
        open(os.path.join(OUT, fn), "w", encoding="utf-8").write(
            "[gd_scene format=3]\n\n" + "\n".join(self.ext) + "\n\n" + "\n".join(self.sub) + "\n" + "\n\n".join(self.nodes) + "\n")
        print("saved", fn)


def pos(x, y, z):
    return "Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %.3f, %.3f, %.3f)" % (x, y, z)


def v3(v):
    return "Vector3(%.3f, %.3f, %.3f)" % v


def loop_curve(sc, rid, pts):
    """Curve3D khép kín, mượt (tay nắm Catmull-Rom)."""
    n = len(pts)
    data = []
    for i in range(n + 1):
        p = pts[i % n]
        a, b = pts[(i - 1) % n], pts[(i + 1) % n]
        t = tuple((b[k] - a[k]) / 6.0 for k in range(3))
        data += [tuple(-c for c in t), t, p]
    flat = ", ".join("%.3f, %.3f, %.3f" % v for v in data)
    return sc.add_sub("Curve3D", rid, '_data = {\n"points": PackedVector3Array(%s),\n"tilts": PackedFloat32Array(%s)\n}\npoint_count = %d'
                      % (flat, ", ".join("0" for _ in range(n + 1)), n + 1))


def ellipse(cx, cz, rx, rz, y, n=8, wob=0.0, seed=0):
    out = []
    for i in range(n):
        a = 2 * math.pi * i / n
        r = 1 + wob * math.sin(a * 3 + seed)
        out.append((cx + rx * r * math.cos(a), y, cz + rz * r * math.sin(a)))
    return out


def anim(sc, rid, length, tracks, loop=True):
    body = ['resource_name = "%s"' % rid.split("_", 1)[1], "length = %.3f" % length]
    if loop:
        body.append("loop_mode = 1")
    for i, tr in enumerate(tracks):
        kind, path, keys = tr[0], tr[1], tr[2]
        upd = tr[3] if len(tr) > 3 else 0
        body.append('tracks/%d/type = "%s"\ntracks/%d/imported = false\ntracks/%d/enabled = true\ntracks/%d/path = NodePath("%s")'
                    % (i, kind, i, i, i, path))
        body.append("tracks/%d/interp = 1\ntracks/%d/loop_wrap = true" % (i, i))
        times = ", ".join("%.3f" % k[0] for k in keys)
        if kind == "method":
            vals = ", ".join('{"args": [], "method": &"%s"}' % k[1] for k in keys)
            body.append('tracks/%d/keys = {\n"times": PackedFloat32Array(%s),\n"transitions": PackedFloat32Array(%s),\n"values": [%s]\n}'
                        % (i, times, ", ".join("1" for _ in keys), vals))
        else:
            vals = ", ".join(k[1] for k in keys)
            body.append('tracks/%d/keys = {\n"times": PackedFloat32Array(%s),\n"transitions": PackedFloat32Array(%s),\n"update": %d,\n"values": [%s]\n}'
                        % (i, times, ", ".join("1" for _ in keys), upd, vals))
    return sc.add_sub("Animation", rid, "\n".join(body))


def anim_player(sc, name, parent, anims, autoplay):
    lib = sc.add_sub("AnimationLibrary", "lib_%s_%s" % (parent.replace("/", "_").replace(".", "root"), name), '_data = {\n%s\n}' % ",\n".join('&"%s": %s' % (k, v) for k, v in anims.items()))
    sc.node(name, "AnimationPlayer", parent, 'libraries = {\n&"": %s\n}\nautoplay = &"%s"' % (lib, autoplay))


def flat_sprite(sc, name, parent, tex, y, extra=""):
    """Sprite nằm ngang (nhìn từ trên xuống): cá dưới nước, lá sen, chuồn chuồn."""
    sc.node(name, "Sprite3D", parent, "transform = %s\naxis = 1\npixel_size = %.3f\ntexture_filter = 0\nalpha_cut = 1\nshaded = true\n"
            "cast_shadow = 0\ntexture = %s\n%s" % (pos(0, y, 0), PX, sc.tex(tex), extra))


def prop(sc, name, parent, tex, x, z, sway=0.0, flip=False, y=0.0):
    p = sc.res("PackedScene", "res://scenes/village/prop.tscn", "prop")
    body = "transform = %s\nart = %s" % (pos(x, y, z), sc.tex(tex))
    if sway:
        body += "\nsway = %.2f" % sway
    if flip:
        body += "\nflip = true"
    sc.node(name, None, parent, body, instance=p)


def particle_mat_quad(sc, rid, tex, hframes=1, billboard=3, unshaded=False, alpha_blend=False, size=16):
    mat = sc.add_sub("StandardMaterial3D", rid + "_m",
                     "transparency = %d\nalpha_scissor_threshold = 0.5\n%sshading_mode = %d\nvertex_color_use_as_albedo = true\n"
                     "albedo_texture = %s\ntexture_filter = 0\nbillboard_mode = %d\nbillboard_keep_scale = true\n"
                     "particles_anim_h_frames = %d\nparticles_anim_v_frames = 1\nparticles_anim_loop = false"
                     % (1 if alpha_blend else 2, "", 0 if unshaded else 1, tex, billboard, hframes))
    return sc.add_sub("QuadMesh", rid, "material = %s\nsize = Vector2(%.3f, %.3f)" % (mat, size * PX, size * PX))


# =============================== POND ===============================
R = 4.6
WATER_Y = -0.35          # mặt nước thấp hơn mặt đất (hồ trũng thật)
K = R / 3.4               # hồ to ra: giãn đường bơi cá, vịt, lá sen
AMP, SEED = 0.3, 1.3          # bờ méo (khớp shaders/blob_shape.gdshaderinc)
DOCK_A = math.atan2(-(8.6 - 5.6), -(11.5 - 4.5))   # cầu câu chĩa về phía chợ (hồ ở (11.5, 0, 8.6), khớp tools/gen_village_map.py)
DOCK_W, DOCK_IN, DOCK_OUT = 1.0, 2.3, 0.6


def blob(a):
    s = 0.5 + 0.5 * (0.5 * math.sin(2 * a + SEED) + 0.3 * math.sin(3 * a + 1.7 * SEED) + 0.2 * math.sin(5 * a + 2.3 * SEED))
    return R * (1 - AMP * s)


def shore(a, off=0.0):
    r = blob(a) + off
    return (r * math.cos(a), r * math.sin(a))


sc = Scene()
water_sh = sc.res("Shader", "res://shaders/water_hd2d.gdshader", "water")
ground_sh = sc.res("Shader", "res://shaders/pixel_ground.gdshader", "ground")
sc.res("Script", "res://scripts/life/pond.gd", "pond_sc")
SHAPE = "\nshader_parameter/shape_amp = %.2f\nshader_parameter/shape_seed = %.2f" % (AMP, SEED)
water_mat = sc.add_sub("ShaderMaterial", "water_mat", "shader = %s\nshader_parameter/size_m = %.2f%s" % (water_sh, 2 * R, SHAPE))
bed_mat = sc.add_sub("ShaderMaterial", "bed_mat", "shader = %s\nshader_parameter/tex_a = %s\nshader_parameter/tex_b = %s\nshader_parameter/b_amount = 0.4\nshader_parameter/vary_tiles = true%s"
                     % (ground_sh, sc.tex("sand", "res://assets/world/textures/hd2d/sand.png"), sc.tex("pebbles", "res://assets/world/textures/hd2d/tiles/pebbles.png"), SHAPE))
sc.node("Pond", "Node3D", None, 'script = ExtResource("pond_sc")\nradius = %.2f\nwater_y = %.2f\nshape_amp = %.2f\nshape_seed = %.2f' % (R, WATER_Y, AMP, SEED))
# lòng hồ cát: cùng hình bờ, rộng hơn 15% -> viền cát quanh bờ
bed = sc.add_sub("PlaneMesh", "bed_mesh", "size = Vector2(%.2f, %.2f)" % (2 * R * 1.15, 2 * R * 1.15))
sc.node("Bed", "MeshInstance3D", ".", "transform = %s\nmaterial_override = %s\nmesh = %s" % (pos(0, 0.006, 0), bed_mat, bed))
wmesh = sc.add_sub("PlaneMesh", "water_mesh", "size = Vector2(%.2f, %.2f)" % (2 * R, 2 * R))
sc.node("Water", "MeshInstance3D", ".", "transform = %s\nmaterial_override = %s\nmesh = %s\ncast_shadow = 0" % (pos(0, WATER_Y, 0), water_mat, wmesh))
# va chạm theo đúng bờ, chừa hành lang cầu gỗ (đi ra được tới đầu cầu)
ux, uz = -math.cos(DOCK_A), -math.sin(DOCK_A)          # hướng vào tâm hồ
px_, pz_ = -uz * DOCK_W / 2, ux * DOCK_W / 2           # nửa bề rộng cầu
rs = blob(DOCK_A)
poly = []
N = 72
for i in range(N):
    a = DOCK_A + 2 * math.pi * i / N
    if i == 0:
        s0 = (rs * math.cos(DOCK_A), rs * math.sin(DOCK_A))
        e = (s0[0] + ux * DOCK_IN, s0[1] + uz * DOCK_IN)
        poly += [(s0[0] - px_ * 1.0 - ux * 0.2, s0[1] - pz_ - uz * 0.2), (e[0] - px_, e[1] - pz_), (e[0] + px_, e[1] + pz_), (s0[0] + px_ - ux * 0.2, s0[1] + pz_ - uz * 0.2)]
        continue
    if abs(math.remainder(a - DOCK_A, 2 * math.pi)) < 0.2:
        continue
    poly.append(shore(a, 0.5))   # chặn giữa bãi cát (đi xuống gần mép nước)
cshape = "PackedVector2Array(%s)" % ", ".join("%.3f, %.3f" % p for p in poly)
sc.node("Collider", "StaticBody3D", ".")
sc.node("Shape", "CollisionPolygon3D", "Collider", "transform = Transform3D(1, 0, 0, 0, 0, -1, 0, 1, 0, 0, 0, 0)\ndepth = 2.0\npolygon = %s" % cshape)
sc.node("Life", "Node3D", ".", "transform = %s" % pos(0, WATER_Y, 0))   # mọi thứ trong Life nằm ở mặt nước

# --- cầu gỗ câu cá (ván PixelLab, cọc chìm xuống nước) ---
plank_tex = sc.tex("planks", "res://assets/world/textures/hd2d/beam.png")
plank_m = sc.add_sub("StandardMaterial3D", "plank_m", "albedo_texture = %s\ntexture_filter = 0\nuv1_scale = Vector3(0.868, 0.868, 0.868)\nuv1_triplanar = true\nuv1_world_triplanar = true\nroughness = 1.0" % plank_tex)
dock_len = DOCK_IN + DOCK_OUT
cx, cz = (rs - (DOCK_IN - DOCK_OUT) / 2) * math.cos(DOCK_A), (rs - (DOCK_IN - DOCK_OUT) / 2) * math.sin(DOCK_A)
yaw = math.atan2(ux, uz)
cy, sy = math.cos(yaw), math.sin(yaw)


def rot_tf(x, y, z):
    return "Transform3D(%.5f, 0, %.5f, 0, 1, 0, %.5f, 0, %.5f, %.3f, %.3f, %.3f)" % (cy, sy, -sy, cy, x, y, z)


deck = sc.add_sub("BoxMesh", "deck_mesh", "material = %s\nsize = Vector3(%.2f, 0.06, %.2f)" % (plank_m, DOCK_W, dock_len))
sc.node("Dock", "Node3D", ".", "transform = %s" % rot_tf(cx, 0, cz))
sc.node("Deck", "MeshInstance3D", "Dock", "transform = %s\nmesh = %s" % (pos(0, 0.05, 0), deck))
post = sc.add_sub("BoxMesh", "post_mesh", "material = %s\nsize = Vector3(0.14, 1.3, 0.14)" % plank_m)
for i, zz in enumerate([-dock_len / 2 + 0.1, -dock_len / 6, dock_len / 6, dock_len / 2 - 0.1]):
    for j, xx in enumerate([-DOCK_W / 2, DOCK_W / 2]):
        sc.node("Post%d%d" % (i, j), "MeshInstance3D", "Dock", "transform = %s\nmesh = %s" % (pos(xx, -0.55, zz), post))
# đồ câu cá ở đầu cầu (+Z của Dock = hướng ra giữa hồ)
end = dock_len / 2
for name, tex, x, z in [("Stool", "log_stool", 0.15, end - 0.45), ("Bait", "bait_bucket", -0.3, end - 0.3), ("Rod", "fishing_rod", 0.38, end - 0.15),
                        ("Basket", "fish_basket", -0.32, end - 0.75), ("Sign", "fishing_sign", -0.75, -end + 0.1), ("Lamp", "pole_lantern", 0.75, -end + 0.2),
                        ("Mooring", "mooring_post", 0.58, end - 0.05), ("Crate", "fish_crate", -0.9, -end + 0.6), ("Net", "fishing_net", 0.95, -end + 0.75)]:
    prop(sc, name, "Dock", tex, x, z, y=0.08 if z > -end + 0.4 else 0.0)
sc.node("LampLight", "OmniLight3D", "Dock", "transform = %s\nlight_color = Color(1, 0.72, 0.4, 1)\nlight_energy = 0.9\nomni_range = 3.5\nshadow_enabled = true" % pos(0.75, 1.1, -end + 0.2))
# phao câu nổi trước đầu cầu, nhấp nhô; chỗ người chơi ngồi câu (dùng cho tính năng câu cá sau này)
sc.node("Bobber", "Node3D", "Dock", "transform = %s" % pos(0.4, WATER_Y, end + 0.9))
prop(sc, "Float", "Dock/Bobber", "bobber", 0, 0, y=0.0)
a = anim(sc, "a_bobber", 2.4, [("value", "Float:position", [(0, "Vector3(0, -0.02, 0)"), (1.2, "Vector3(0, 0.03, 0)"), (2.4, "Vector3(0, -0.02, 0)")])])
anim_player(sc, "Anim", "Dock/Bobber", {"bob": a}, "bob")
sc.node("FishingSpot", "Marker3D", "Dock", "transform = %s" % pos(0.1, 0, end - 0.4))

# --- cá bơi dưới nước: mỗi con một vòng Path3D, AnimationPlayer chạy progress_ratio ---
FISH = [("koi", 1.5, 1.0, 14.0, 0), ("koi_white", 1.1, 1.4, 18.0, 1.3), ("carp", 0.8, 0.6, 11.0, 2.1), ("fish_grey", 1.6, 1.2, 22.0, 4.0)]
for i, (tex, rx, rz, period, seed) in enumerate(FISH):
    cname = "Fish%d" % i
    curve = loop_curve(sc, "fish_curve%d" % i, ellipse(0.1 * i, -0.1 * i, rx * 1.25 * K, rz * 1.25 * K, 0.012, 9, 0.18, seed))
    sc.node(cname, "Path3D", "Life", "curve = %s" % curve)
    sc.node("Follow", "PathFollow3D", "Life/" + cname, "rotation_mode = 1\nloop = true")
    flat_sprite(sc, "Body", "Life/%s/Follow" % cname, tex, 0.0)
    a = anim(sc, "a_swim%d" % i, period, [("value", "Follow:progress_ratio", [(0, "0.0"), (period, "1.0")])])
    anim_player(sc, "Anim", "Life/" + cname, {"swim": a}, "swim")

# --- lá sen (nổi, lắc nhẹ) ---
PADS = [(-1.6, 0.8, "lilypad"), (-0.9, 1.45, "lily_lotus"), (1.7, -1.2, "lilypad"), (1.15, 1.55, "lilypad"), (0.4, 1.9, "lily_lotus"), (2.0, 0.4, "lilypad"), (1.3, 0.9, "lilypad")]
for i, (x, z, tex) in enumerate(PADS):
    sc.node("Pad%d" % i, "Node3D", "Life", "transform = %s" % pos(x * K, 0, z * K))
    flat_sprite(sc, "Leaf", "Life/Pad%d" % i, tex, 0.036)
    rot = lambda d: "Vector3(0, %.4f, 0)" % math.radians(d)
    a = anim(sc, "a_bob%d" % i, 6.0 + i, [("value", "Leaf:rotation", [(0, rot(-4)), ((6.0 + i) / 2, rot(5)), (6.0 + i, rot(-4))])])
    anim_player(sc, "Anim", "Life/Pad%d" % i, {"bob": a}, "bob")

# --- FX dùng chung: splash (giọt nước) + gợn sóng ---
drop_mat = sc.add_sub("StandardMaterial3D", "drop_m", "shading_mode = 0\nalbedo_color = Color(0.92, 1, 1, 1)\nbillboard_mode = 3\nvertex_color_use_as_albedo = true")
drop_mesh = sc.add_sub("QuadMesh", "drop_mesh", "material = %s\nsize = Vector2(0.072, 0.072)" % drop_mat)
drop_pm = sc.add_sub("ParticleProcessMaterial", "drop_pm",
                     "direction = Vector3(0, 1, 0)\nspread = 35.0\ninitial_velocity_min = 1.6\ninitial_velocity_max = 2.8\ngravity = Vector3(0, -9, 0)\n"
                     "emission_shape = 1\nemission_sphere_radius = 0.12")
ring_grad = sc.add_sub("Gradient", "ring_grad", "offsets = PackedFloat32Array(0, 0.2, 1)\ncolors = PackedColorArray(1, 1, 1, 0, 1, 1, 1, 0.9, 1, 1, 1, 0)")
ring_gt = sc.add_sub("GradientTexture1D", "ring_gt", "gradient = %s" % ring_grad)
ring_curve = sc.add_sub("Curve", "ring_scale", "_data = [Vector2(0, 0.35), 0.0, 1.0, 0, 0, Vector2(1, 1), 0.0, 0.0, 0, 0]\npoint_count = 2")
ring_ct = sc.add_sub("CurveTexture", "ring_ct", "curve = %s" % ring_curve)
ring_pm = sc.add_sub("ParticleProcessMaterial", "ring_pm",
                     "gravity = Vector3(0, 0, 0)\nscale_curve = %s\ncolor_ramp = %s" % (ring_ct, ring_gt))
ring_m = sc.add_sub("StandardMaterial3D", "ring_m", "transparency = 1\nshading_mode = 0\nvertex_color_use_as_albedo = true\nalbedo_texture = %s\ntexture_filter = 0" % sc.tex("ripple"))
ring_mesh = sc.add_sub("QuadMesh", "ring_mesh", "material = %s\nsize = Vector2(0.576, 0.576)\norientation = 1" % ring_m)
VIS = "visibility_aabb = AABB(-5, -1, -5, 10, 4, 10)"


def splash(parent, x, z):
    sc.node("Splash", "GPUParticles3D", parent, "transform = %s\nemitting = false\namount = 14\nlifetime = 0.7\none_shot = true\nexplosiveness = 0.95\n%s\n"
            "process_material = %s\ndraw_pass_1 = %s\ncast_shadow = 0" % (pos(x, 0.04, z), VIS, drop_pm, drop_mesh))
    sc.node("Ring", "GPUParticles3D", parent, "transform = %s\nemitting = false\namount = 2\nlifetime = 1.4\none_shot = true\nexplosiveness = 0.6\n%s\n"
            "process_material = %s\ndraw_pass_1 = %s\ncast_shadow = 0" % (pos(x, 0.038, z), VIS, ring_pm, ring_mesh))


# --- ếch: ngồi trên lá sen, thỉnh thoảng nhảy xuống nước (splash) rồi trèo lại ---
for i, (pad, land, period, delay) in enumerate([(0, (-0.6, 0.3), 9.0, 2.0), (3, (0.5, 0.7), 12.0, 6.5)]):
    px_, pz_ = PADS[pad][0] * K, PADS[pad][1] * K
    land = (land[0] * K, land[1] * K)
    fname = "Frog%d" % i
    sc.node(fname, "Node3D", "Life")
    prop(sc, "Frog", "Life/" + fname, "frog", px_, pz_, flip=(i == 1), y=0.04)
    splash("Life/" + fname, land[0], land[1])
    t0 = delay
    jump = [(0, v3((px_, 0.04, pz_))), (t0, v3((px_, 0.04, pz_))), (t0 + 0.2, v3(((px_ + land[0]) / 2, 0.45, (pz_ + land[1]) / 2))),
            (t0 + 0.4, v3((land[0], 0.0, land[1]))), (t0 + 2.6, v3((land[0], -0.2, land[1]))), (t0 + 2.7, v3((px_, 0.04, pz_)))]
    tracks = [("value", "Frog:position", jump),
              ("value", "Frog:art", [(0, sc.tex("frog")), (t0, sc.tex("frog_leap")), (t0 + 0.45, sc.tex("frog"))], 1),
              ("value", "Frog:visible", [(0, "true"), (t0 + 0.42, "false"), (t0 + 2.7, "true")], 1),
              ("method", "Splash", [(t0 + 0.4, "restart")]),
              ("method", "Ring", [(t0 + 0.4, "restart")])]
    a = anim(sc, "a_hop%d" % i, period, tracks)
    anim_player(sc, "Anim", "Life/" + fname, {"hop": a}, "hop")

# --- cá nhảy khỏi mặt nước ---
sc.node("Jumper", "Node3D", "Life")
prop(sc, "Fish", "Life/Jumper", "koi", 0.4, -0.6)
splash("Life/Jumper", 0.4, -0.6)
tj = 5.0
a = anim(sc, "a_jump", 11.0, [
    ("value", "Fish:position", [(0, v3((0.0, -0.4, -0.6))), (tj, v3((0.0, -0.4, -0.6))), (tj + 0.25, v3((0.4, 0.55, -0.6))), (tj + 0.5, v3((0.8, -0.4, -0.6)))]),
    ("value", "Fish:visible", [(0, "false"), (tj, "true"), (tj + 0.5, "false")], 1),
    ("method", "Splash", [(tj + 0.02, "restart"), (tj + 0.48, "restart")]),
    ("method", "Ring", [(tj + 0.5, "restart")])])
anim_player(sc, "Anim", "Life/Jumper", {"jump": a}, "jump")

# --- gợn sóng lăn tăn ngẫu nhiên (cá đớp mồi) ---
amb_pm = sc.add_sub("ParticleProcessMaterial", "amb_pm", "emission_shape = 3\nemission_box_extents = Vector3(%.2f, 0, %.2f)\ngravity = Vector3(0, 0, 0)\nscale_curve = %s\ncolor_ramp = %s"
                    % (R * 0.55, R * 0.55, ring_ct, ring_gt))
sc.node("Ripples", "GPUParticles3D", "Life", "transform = %s\namount = 3\nlifetime = 2.2\nrandomness = 0.8\n%s\nprocess_material = %s\ndraw_pass_1 = %s\ncast_shadow = 0"
        % (pos(0, 0.037, 0), VIS, amb_pm, ring_mesh))

# --- chuồn chuồn: bay lượn, lao rồi dừng ---
for i, (tex, rx, rz, y, period) in enumerate([("dragonfly_blue", 1.6, 1.1, 0.8, 9.0), ("dragonfly_red", 1.0, 1.5, 1.1, 12.0)]):
    cname = "Dragonfly%d" % i
    curve = loop_curve(sc, "fly_curve%d" % i, ellipse(0.4 - 0.8 * i, 0.3, rx * 1.3, rz * 1.3, y, 7, 0.35, i * 2.0))
    sc.node(cname, "Path3D", "Life", "curve = %s" % curve)
    sc.node("Follow", "PathFollow3D", "Life/" + cname, "rotation_mode = 1\nloop = true")
    flat_sprite(sc, "Body", "Life/%s/Follow" % cname, tex, 0.0)
    keys, t, p = [], 0.0, 0.0
    step = period / 6
    for k in range(6):   # lao nhanh 0.35 s, dừng lơ lửng phần còn lại
        keys += [(t, "%.3f" % p), (t + 0.35, "%.3f" % (p + 1 / 6))]
        t += step
        p += 1 / 6
    keys.append((period, "1.0"))
    bob = [(0, "Vector3(0, 0, 0)"), (0.15, "Vector3(0, 0.05, 0)"), (0.3, "Vector3(0, 0, 0)")]
    a = anim(sc, "a_fly%d" % i, period, [("value", "Follow:progress_ratio", keys)])
    b = anim(sc, "a_hover%d" % i, 0.3, [("value", "Follow/Body:position", bob)])
    anim_player(sc, "Anim", "Life/" + cname, {"fly": a}, "fly")
    anim_player(sc, "Hover", "Life/" + cname, {"hover": b}, "hover")

# --- vịt mẹ + 2 vịt con bơi vòng, để lại gợn ---
wake_pm = sc.add_sub("ParticleProcessMaterial", "wake_pm", "gravity = Vector3(0, 0, 0)\nscale_curve = %s\ncolor_ramp = %s" % (ring_ct, ring_gt))
duck_curve = loop_curve(sc, "duck_curve", ellipse(0.3, 0.3, 1.9 * K, 1.5 * K, 0.03, 10, 0.1, 1.0))
sc.node("Ducks", "Path3D", "Life", "curve = %s" % duck_curve)
for j, (tex, off) in enumerate([("duck", 0.0), ("duckling", 0.05), ("duckling", 0.09)]):
    sc.node("Follow%d" % j, "PathFollow3D", "Life/Ducks", "rotation_mode = 0\nloop = true")
    prop(sc, "Duck", "Life/Ducks/Follow%d" % j, tex, 0, 0)
    sc.node("Wake", "GPUParticles3D", "Life/Ducks/Follow%d" % j, "transform = %s\namount = 4\nlifetime = 1.6\nlocal_coords = false\n%s\nprocess_material = %s\ndraw_pass_1 = %s\ncast_shadow = 0"
            % (pos(0, 0.008, 0), VIS, wake_pm, ring_mesh))
tracks = [("value", "Follow%d:progress_ratio" % j, [(0, "%.3f" % (-off % 1.0)), (30.0, "%.3f" % ((-off % 1.0) + 1.0))]) for j, off in enumerate([0.0, 0.05, 0.09])]
anim_player(sc, "Anim", "Life/Ducks", {"paddle": anim(sc, "a_paddle", 30.0, tracks)}, "paddle")

# --- bờ: đá + rùa, sậy, bồn bồn, hoa diên vĩ (đung đưa) ---
def near_dock(a):
    return abs(math.remainder(a - DOCK_A, 2 * math.pi)) < 0.45


ra = 0.35   # đá + rùa ở bờ phía trong
rx_, rz_ = shore(ra, -0.15)
prop(sc, "Rocks", "Life", "pond_rocks", rx_, rz_)
prop(sc, "Turtle", "Life", "turtle", rx_, rz_ + 0.02, y=0.22)
# sậy / bồn bồn / diên vĩ mọc theo bờ thật, chừa lối cầu
k = 0
for i in range(22):
    a = DOCK_A + 0.6 + i * (2 * math.pi - 1.2) / 21
    if near_dock(a) or abs(math.remainder(a - ra, 2 * math.pi)) < 0.25:
        continue
    x, z = shore(a, -0.12 - 0.2 * ((i * 7) % 3) / 2)   # mọc dưới nước sát bờ
    prop(sc, "Edge%d" % k, "Life", ["cattail", "reeds", "iris"][i % 3], x, z, sway=0.6, flip=bool(i % 2))
    k += 1
sx, sz = shore(DOCK_A + 1.2, 1.4)
prop(sc, "Snail", "Life", "snail", sx, sz, y=-WATER_Y)
tx, tz = shore(DOCK_A - 1.0, 1.3)
prop(sc, "Toad", "Life", "toad", tx, tz, flip=True, y=-WATER_Y)

# --- âm thanh: nạp file nếu có (assets/audio/sfx/pond_ambience.* ) ---
sc.node("Ambience", "AudioStreamPlayer3D", ".", "unit_size = 3.0\nmax_distance = 16.0\nvolume_db = -8.0")
sc.save("pond.tscn")

# =============================== SEASON FX ===============================
sc = Scene()
sc.res("Script", "res://scripts/life/season_fx.gd", "sfx_sc")
sc.node("SeasonFX", "Node3D", None, 'script = ExtResource("sfx_sc")')
BIG = "visibility_aabb = AABB(-20, -2, -16, 40, 14, 32)"


def falling(name, tex_atlas, frames, seasons, amount, extra_meta=""):
    mesh = particle_mat_quad(sc, name + "_q", sc.tex(tex_atlas), hframes=frames)
    pm = sc.add_sub("ParticleProcessMaterial", name + "_pm",
                    "emission_shape = 3\nemission_box_extents = Vector3(16, 1.2, 12)\ndirection = Vector3(1, -0.2, 0.3)\nspread = 30.0\n"
                    "initial_velocity_min = 0.3\ninitial_velocity_max = 0.8\ngravity = Vector3(0.25, -0.55, 0)\nangle_min = -180.0\nangle_max = 180.0\n"
                    "angular_velocity_min = -90.0\nangular_velocity_max = 90.0\nturbulence_enabled = true\nturbulence_noise_strength = 0.6\n"
                    "turbulence_noise_scale = 3.0\nturbulence_influence_min = 0.08\nturbulence_influence_max = 0.2\nanim_offset_max = 1.0")
    sc.node(name, "GPUParticles3D", ".", 'transform = %s\namount = %d\nlifetime = 12.0\npreprocess = 12.0\n%s\nprocess_material = %s\ndraw_pass_1 = %s\n'
            'metadata/seasons = "%s"%s' % (pos(0, 3.2, 0), amount, BIG, pm, mesh, seasons, extra_meta))


falling("Leaves", "atlas_leaves_autumn", 3, "autumn", 70)
falling("Petals", "atlas_spring", 2, "spring", 50)

# bướm: bay lượn thấp, ban ngày, xuân + hè
bmesh = particle_mat_quad(sc, "bfly_q", sc.tex("atlas_butterflies"), hframes=2)
bpm = sc.add_sub("ParticleProcessMaterial", "bfly_pm",
                 "emission_shape = 3\nemission_box_extents = Vector3(13, 0.4, 9)\ngravity = Vector3(0, 0, 0)\ninitial_velocity_min = 0.2\ninitial_velocity_max = 0.5\n"
                 "spread = 180.0\nturbulence_enabled = true\nturbulence_noise_strength = 1.2\nturbulence_noise_scale = 1.5\nturbulence_noise_speed = Vector3(0.3, 0.1, 0.2)\n"
                 "turbulence_influence_min = 0.3\nturbulence_influence_max = 0.5\nanim_offset_max = 1.0")
sc.node("Butterflies", "GPUParticles3D", ".", 'transform = %s\namount = 12\nlifetime = 16.0\npreprocess = 16.0\n%s\nprocess_material = %s\ndraw_pass_1 = %s\n'
        'metadata/seasons = "spring,summer"\nmetadata/day_only = true' % (pos(0, 0.9, 0), BIG, bpm, bmesh))

# bụi nắng lấp lánh (ngày, trừ đông)
dmesh = particle_mat_quad(sc, "dust_q", sc.tex("sparkle", "res://assets/fx/particles/sparkle.png"), unshaded=True, alpha_blend=True, size=8)
dgrad = sc.add_sub("Gradient", "dust_grad", "offsets = PackedFloat32Array(0, 0.3, 0.7, 1)\ncolors = PackedColorArray(1, 0.95, 0.7, 0, 1, 0.95, 0.7, 0.8, 1, 0.95, 0.7, 0.8, 1, 0.95, 0.7, 0)")
dgt = sc.add_sub("GradientTexture1D", "dust_gt", "gradient = %s" % dgrad)
dpm = sc.add_sub("ParticleProcessMaterial", "dust_pm",
                 "emission_shape = 3\nemission_box_extents = Vector3(14, 1.2, 10)\ngravity = Vector3(0.05, 0.02, 0)\ninitial_velocity_min = 0.02\ninitial_velocity_max = 0.08\n"
                 "spread = 180.0\nturbulence_enabled = true\nturbulence_noise_strength = 0.3\ncolor_ramp = %s" % dgt)
sc.node("Dust", "GPUParticles3D", ".", 'transform = %s\namount = 70\nlifetime = 9.0\npreprocess = 9.0\n%s\nprocess_material = %s\ndraw_pass_1 = %s\ncast_shadow = 0\n'
        'metadata/seasons = "spring,summer,autumn"\nmetadata/day_only = true' % (pos(0, 1.4, 0), BIG, dpm, dmesh))

# sương mù sát đất ở rìa làng (FogVolume, cần volumetric fog trong Environment)
fogm = sc.add_sub("FogMaterial", "mist_mat", "density = 0.35\nalbedo = Color(0.9, 0.93, 1, 1)\nheight_falloff = 2.0\nedge_fade = 0.6")
for i, (x, z, sx, sz) in enumerate([(-12, 6, 8, 5), (12, 7, 8, 5), (0, 10.5, 12, 3), (-13, -6, 6, 6), (13, -7, 6, 6)]):
    sc.node("Mist%d" % i, "FogVolume", ".", 'transform = %s\nsize = Vector3(%d, 1.2, %d)\nshape = 3\nmaterial = %s\nmetadata/seasons = "autumn,winter,spring"'
            % (pos(x, 0.3, z), sx, sz, fogm))
sc.node("Wind", "AudioStreamPlayer", ".", 'volume_db = -14.0')
sc.save("season_fx.tscn")


# =============================== HỒ LỚN (scenes/life/lake_life.tscn) ===============================
# Toạ độ thế giới (đặt node ở gốc). Mặt nước hồ lớn y = LW (khớp MapFeatures.lake_water_y).
# Cá bơi dưới nước, 3 vùng cá "sôi" (gợn lăn tăn + cá nhảy, chỗ câu ngon), vịt + thiên nga, hải âu bay vòng,
# hải âu đứng đầu cầu, diệc + bói cá ở mũi đá, thuyền neo cạnh cầu, thuyền đánh cá cạnh đảo, thuyền buồm trôi xa.
LW = -0.35
sc = Scene()
sc.node("LakeLife", "Node3D", None, "")
drop_mat = sc.add_sub("StandardMaterial3D", "drop_m", "shading_mode = 0\nalbedo_color = Color(0.92, 1, 1, 1)\nbillboard_mode = 3\nvertex_color_use_as_albedo = true")
drop_mesh = sc.add_sub("QuadMesh", "drop_mesh", "material = %s\nsize = Vector2(0.072, 0.072)" % drop_mat)
drop_pm = sc.add_sub("ParticleProcessMaterial", "drop_pm",
                     "direction = Vector3(0, 1, 0)\nspread = 35.0\ninitial_velocity_min = 1.6\ninitial_velocity_max = 2.8\ngravity = Vector3(0, -9, 0)\n"
                     "emission_shape = 1\nemission_sphere_radius = 0.12")
ring_grad = sc.add_sub("Gradient", "ring_grad", "offsets = PackedFloat32Array(0, 0.2, 1)\ncolors = PackedColorArray(1, 1, 1, 0, 1, 1, 1, 0.9, 1, 1, 1, 0)")
ring_gt = sc.add_sub("GradientTexture1D", "ring_gt", "gradient = %s" % ring_grad)
ring_curve = sc.add_sub("Curve", "ring_scale", "_data = [Vector2(0, 0.35), 0.0, 1.0, 0, 0, Vector2(1, 1), 0.0, 0.0, 0, 0]\npoint_count = 2")
ring_ct = sc.add_sub("CurveTexture", "ring_ct", "curve = %s" % ring_curve)
ring_pm = sc.add_sub("ParticleProcessMaterial", "ring_pm", "gravity = Vector3(0, 0, 0)\nscale_curve = %s\ncolor_ramp = %s" % (ring_ct, ring_gt))
ring_m = sc.add_sub("StandardMaterial3D", "ring_m", "transparency = 1\nshading_mode = 0\nvertex_color_use_as_albedo = true\nalbedo_texture = %s\ntexture_filter = 0" % sc.tex("ripple"))
ring_mesh = sc.add_sub("QuadMesh", "ring_mesh", "material = %s\nsize = Vector2(0.576, 0.576)\norientation = 1" % ring_m)
VIS = "visibility_aabb = AABB(-12, -2, -12, 24, 10, 24)"
boil_pm = sc.add_sub("ParticleProcessMaterial", "boil_pm", "emission_shape = 3\nemission_box_extents = Vector3(0.9, 0, 0.7)\ngravity = Vector3(0, 0, 0)\nscale_curve = %s\ncolor_ramp = %s" % (ring_ct, ring_gt))


def splash2(parent, x, z):
    sc.node("Splash", "GPUParticles3D", parent, "transform = %s\nemitting = false\namount = 14\nlifetime = 0.7\none_shot = true\nexplosiveness = 0.95\n%s\n"
            "process_material = %s\ndraw_pass_1 = %s\ncast_shadow = 0" % (pos(x, 0.04, z), VIS, drop_pm, drop_mesh))
    sc.node("Ring", "GPUParticles3D", parent, "transform = %s\nemitting = false\namount = 2\nlifetime = 1.4\none_shot = true\nexplosiveness = 0.6\n%s\n"
            "process_material = %s\ndraw_pass_1 = %s\ncast_shadow = 0" % (pos(x, 0.038, z), VIS, ring_pm, ring_mesh))


# --- cá bơi dưới nước (vòng lớn ở chỗ sâu) ---
LFISH = [("ember_carp", -8.0, 19.2, 2.6, 1.3, 22.0), ("thunder_eel", -3.0, 20.6, 3.0, 1.1, 26.0), ("spike_puffer", 5.0, 20.2, 2.2, 1.4, 18.0),
         ("ice_perch", 12.0, 19.6, 2.0, 1.1, 20.0), ("ink_squid", -14.5, 18.6, 1.6, 0.9, 15.0), ("mist_fish", 1.2, 17.4, 1.8, 0.8, 17.0),
         ("ember_carp", 9.0, 16.4, 1.5, 0.7, 14.0), ("thunder_eel", -10.5, 21.2, 2.4, 1.0, 24.0)]
for i, (tex, cx, cz, rx, rz, period) in enumerate(LFISH):
    cname = "Fish%d" % i
    sc.node(cname, "Path3D", ".", "curve = %s" % loop_curve(sc, "lf_curve%d" % i, ellipse(cx, cz, rx, rz, LW - 0.12, 9, 0.2, i * 1.7)))
    sc.node("Follow", "PathFollow3D", cname, "rotation_mode = 1\nloop = true")
    flat_sprite(sc, "Body", cname + "/Follow", tex + "_swim", 0.0, "hframes = 8")
    anim_player(sc, "Anim", cname, {"swim": anim(sc, "a_lswim%d" % i, period, [("value", "Follow:progress_ratio", [(0, "0.0"), (period, "1.0")])])}, "swim")
    # vẫy đuôi: 8 khung PixelLab (assets/world/life/<cá>_swim.png), 0.8 s một vòng
    wag = 0.8 + 0.1 * (i % 3)
    anim_player(sc, "Wag", cname, {"wag": anim(sc, "a_lwag%d" % i, wag, [("value", "Follow/Body:frame", [(wag * f / 8, str(f)) for f in range(8)], 1)])}, "wag")

# --- vùng cá sôi: bầy cá con tí hon (6-8 px, PixelLab vẽ đúng cỡ) nhảy liên tục bằng GPUParticles3D ---
# chuỗi hạt: Launch (vương miện nước bắn lên lúc cá rời mặt nước) -sub AT_START-> Fry (cá con bay vòng cung)
# -sub AT_END-> SplashIn (giọt nước bắn khi cá rơi lại). Gợn sóng nhỏ dày đặc liên tục. Thỉnh thoảng một con cá lớn nhảy.
HOT = [(2.4, 19.7), (-7.0, 17.9), (-11.6, 16.8)]
HOT_FRY = [("fry_ember_a", "fry_eel", "fry_silver_a"), ("fry_mist", "fry_ice", "fry_silver_b"), ("fry_puffer", "fry_ember_b", "fry_silver_a")]
HOT_BIG = ["ember_carp_jump", "mist_fish_jump", "spike_puffer_jump"]
sring_m = sc.add_sub("StandardMaterial3D", "sring_m", "transparency = 1\nshading_mode = 0\nvertex_color_use_as_albedo = true\nalbedo_texture = %s\ntexture_filter = 0" % sc.tex("ripple"))
sring_mesh = sc.add_sub("QuadMesh", "sring_mesh", "material = %s\nsize = Vector2(0.288, 0.288)\norientation = 1" % sring_m)
fry_curve = sc.add_sub("Curve", "fry_scale", "_data = [Vector2(0, 0.6), 0.0, 0.0, 0, 0, Vector2(0.15, 1), 0.0, 0.0, 0, 0, Vector2(1, 1), 0.0, 0.0, 0, 0]\npoint_count = 3")
fry_ct = sc.add_sub("CurveTexture", "fry_ct", "curve = %s" % fry_curve)
crown_curve = sc.add_sub("Curve", "crown_scale", "_data = [Vector2(0, 0.3), 0.0, 4.0, 0, 0, Vector2(0.4, 1), 0.0, 0.0, 0, 0, Vector2(1, 0.7), 0.0, 0.0, 0, 0]\npoint_count = 3")
crown_ct = sc.add_sub("CurveTexture", "crown_ct", "curve = %s" % crown_curve)
fade = sc.add_sub("Gradient", "fade_grad", "offsets = PackedFloat32Array(0, 0.7, 1)\ncolors = PackedColorArray(1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0)")
fade_gt = sc.add_sub("GradientTexture1D", "fade_gt", "gradient = %s" % fade)
launch_pm = sc.add_sub("ParticleProcessMaterial", "launch_pm",
    "emission_shape = 3\nemission_box_extents = Vector3(0.8, 0, 0.6)\ngravity = Vector3(0, 0, 0)\nscale_curve = %s\ncolor_ramp = %s\n"
    "sub_emitter_mode = 4\nsub_emitter_amount_at_start = 1" % (crown_ct, fade_gt))
fry_pm = sc.add_sub("ParticleProcessMaterial", "fry_pm",
    "direction = Vector3(0, 1, 0)\nspread = 22.0\ninitial_velocity_min = 1.7\ninitial_velocity_max = 2.3\ngravity = Vector3(0, -9.0, 0)\n"
    "scale_curve = %s\nsub_emitter_mode = 2\nsub_emitter_amount_at_end = 6" % fry_ct)
sdrop_pm = sc.add_sub("ParticleProcessMaterial", "sdrop_pm",
    "direction = Vector3(0, 1, 0)\nspread = 50.0\ninitial_velocity_min = 0.7\ninitial_velocity_max = 1.5\ngravity = Vector3(0, -9, 0)\ncolor_ramp = %s" % fade_gt)
sring_pm = sc.add_sub("ParticleProcessMaterial", "sring_pm",
    "emission_shape = 3\nemission_box_extents = Vector3(1.0, 0, 0.8)\ngravity = Vector3(0, 0, 0)\nscale_curve = %s\ncolor_ramp = %s" % (ring_ct, ring_gt))
crown_mesh = particle_mat_quad(sc, "crown_q", sc.tex("splash_crown"), unshaded=True, size=16)
for h, (hx, hz) in enumerate(HOT):
    hn = "Boil%d" % h
    sc.node(hn, "Node3D", ".", "transform = %s" % pos(hx, LW, hz))
    sc.node("Ripples", "GPUParticles3D", hn, "transform = %s\namount = 26\nlifetime = 0.9\nrandomness = 0.8\n%s\nprocess_material = %s\ndraw_pass_1 = %s\ncast_shadow = 0"
            % (pos(0, 0.038, 0), VIS, sring_pm, sring_mesh))
    for k, fry in enumerate(HOT_FRY[h]):
        fq = particle_mat_quad(sc, "fry_q%d_%d" % (h, k), sc.tex(fry), unshaded=True, size=16)
        dq = sc.add_sub("QuadMesh", "sdrop_q%d_%d" % (h, k), "material = %s\nsize = Vector2(0.036, 0.036)" % drop_mat)
        base = "%s/School%d" % (hn, k)
        sc.node("School%d" % k, "Node3D", hn, "")
        # đích phụ khai báo trước, nguồn trỏ tới bằng NodePath tương đối
        sc.node("SplashIn", "GPUParticles3D", base, "emitting = false\namount = 36\nlifetime = 0.42\n%s\nprocess_material = %s\ndraw_pass_1 = %s\ncast_shadow = 0" % (VIS, sdrop_pm, dq))
        sc.node("Fry", "GPUParticles3D", base, "emitting = false\namount = 8\nlifetime = 0.46\n%s\nsub_emitter = NodePath(\"../SplashIn\")\nprocess_material = %s\ndraw_pass_1 = %s\ncast_shadow = 0" % (VIS, fry_pm, fq))
        sc.node("Launch", "GPUParticles3D", base, "transform = %s\namount = %d\nlifetime = 0.55\nrandomness = 0.9\npreprocess = 2.0\n%s\nsub_emitter = NodePath(\"../Fry\")\nprocess_material = %s\ndraw_pass_1 = %s\ncast_shadow = 0"
                % (pos(0, 0.04, 0), 2 + (k == 0), VIS, launch_pm, crown_mesh))
    # cá lớn: lâu lâu mới nhảy một lần (rời nước + rơi xuống đều có splash)
    jn = "%s/BigJump" % hn
    sc.node("BigJump", "Node3D", hn, "")
    ox, oz = 0.2, 0.1
    prop(sc, "Fish", jn, HOT_BIG[h], ox, oz, flip=bool(h % 2))
    splash2(jn, ox, oz)
    per, tj, d = 9.0 + h * 2.3, 2.0 + h * 1.4, (-0.4 if h % 2 else 0.4)
    a = anim(sc, "a_hj%d" % h, per, [
        ("value", "Fish:position", [(0, v3((ox, -0.3, oz))), (tj, v3((ox, -0.3, oz))), (tj + 0.25, v3((ox + d / 2, 0.5, oz))), (tj + 0.5, v3((ox + d, -0.3, oz)))]),
        ("value", "Fish:visible", [(0, "false"), (tj, "true"), (tj + 0.5, "false")], 1),
        ("method", "Splash", [(tj + 0.02, "restart"), (tj + 0.47, "restart")]),
        ("method", "Ring", [(tj + 0.5, "restart")])])
    anim_player(sc, "Anim", jn, {"jump": a}, "jump")

# --- vịt + thiên nga bơi vòng ---
for n, (tex, cx, cz, rx, rz, period, off) in enumerate([("duck", -3.5, 16.4, 2.4, 0.7, 34.0, 0.0), ("duckling", -3.5, 16.4, 2.4, 0.7, 34.0, 0.03),
                                                        ("swan", 6.0, 17.6, 1.6, 0.8, 40.0, 0.0), ("swan", 6.0, 17.6, 1.6, 0.8, 40.0, 0.06)]):
    cname = "Swim%d" % n
    sc.node(cname, "Path3D", ".", "curve = %s" % loop_curve(sc, "sw_curve%d" % n, ellipse(cx, cz, rx, rz, LW + 0.02, 10, 0.1, n)))
    sc.node("Follow", "PathFollow3D", cname, "rotation_mode = 0\nloop = true")
    prop(sc, "Body", cname + "/Follow", tex, 0, 0)
    anim_player(sc, "Anim", cname, {"paddle": anim(sc, "a_sw%d" % n, period, [("value", "Follow:progress_ratio", [(0, "%.3f" % off), (period, "%.3f" % (off + 1.0))])])}, "paddle")

# --- hải âu bay vòng trên cao, vỗ cánh ---
for g, (cx, cz, rx, rz, y, period) in enumerate([(-4.0, 19.0, 7.0, 3.0, 4.2, 24.0), (6.0, 20.0, 5.0, 2.4, 5.0, 19.0), (-12.0, 18.0, 3.5, 2.0, 3.6, 15.0)]):
    cname = "Gull%d" % g
    sc.node(cname, "Path3D", ".", "curve = %s" % loop_curve(sc, "gull_curve%d" % g, ellipse(cx, cz, rx, rz, y, 10, 0.15, g * 2.0)))
    sc.node("Follow", "PathFollow3D", cname, "rotation_mode = 1\nloop = true")
    flat_sprite(sc, "Body", cname + "/Follow", "gull_fly_a", 0.0, "shaded = false")
    fly = anim(sc, "a_gfly%d" % g, period, [("value", "Follow:progress_ratio", [(0, "0.0"), (period, "1.0")])])
    flap = anim(sc, "a_gflap%d" % g, 0.5, [("value", "Follow/Body:texture", [(0, sc.tex("gull_fly_a")), (0.25, sc.tex("gull_fly_b"))], 1)])
    anim_player(sc, "Anim", cname, {"fly": fly}, "fly")
    anim_player(sc, "Flap", cname, {"flap": flap}, "flap")

# --- chim đứng: hải âu đầu cầu câu, diệc + bói cá ở mũi đá ---
prop(sc, "GullPier", ".", "gull_stand", 0.9, 19.3, y=0.11)
prop(sc, "Heron", ".", "heron", -13.0, 15.0, y=0.1)
prop(sc, "Kingfisher", ".", "kingfisher", -14.2, 15.6, y=0.1, flip=True)

# --- thuyền: neo cạnh cầu, thuyền đánh cá cạnh đảo (nhấp nhô), thuyền buồm trôi xa ---
for b, (name, tex, x, z, per) in enumerate([("RowBoat", "boat_moored", 0.6, 17.4, 3.4), ("FishBoat", "boat_fishing", 11.2, 20.2, 4.2), ("RowBoat2", "boat_row", -9.2, 20.4, 3.8)]):
    sc.node(name, "Node3D", ".", "transform = %s" % pos(x, LW + 0.03, z))
    flat_sprite(sc, "Hull", name, tex, 0.0)
    rot = lambda dg: "Vector3(0, 0, %.4f)" % math.radians(dg)
    bob = anim(sc, "a_bob_b%d" % b, per, [("value", "Hull:position", [(0, "Vector3(0, -0.01, 0)"), (per / 2, "Vector3(0, 0.02, 0)"), (per, "Vector3(0, -0.01, 0)")]),
                                          ("value", "Hull:rotation", [(0, rot(-1.5)), (per / 2, rot(1.5)), (per, rot(-1.5))])])
    anim_player(sc, "Anim", name, {"bob": bob}, "bob")
sc.node("Sail", "Path3D", ".", "curve = %s" % loop_curve(sc, "sail_curve", ellipse(0.0, 25.5, 14.0, 2.0, LW + 0.03, 12, 0.05, 3.0)))
sc.node("Follow", "PathFollow3D", "Sail", "rotation_mode = 0\nloop = true")
prop(sc, "Boat", "Sail/Follow", "boat_sail", 0, 0)
anim_player(sc, "Anim", "Sail", {"drift": anim(sc, "a_sail", 120.0, [("value", "Follow:progress_ratio", [(0, "0.0"), (120.0, "1.0")])])}, "drift")
sc.save("lake_life.tscn")
