"""Sinh cảnh hiệu ứng vào scenes/fx/ (docs/vfx_design.md).

Kỹ thuật: hạt = hình xói mòn alpha trên lưới pixel 1:1 (shaders/fx_cell.gdshader),
sóng đất = toạ độ cực + nhiễu, vỡ dần (shaders/fx_ring.gdshader). Màu bảng Endesga 32,
ramp CONSTANT, hạt cập nhật 12 khung/giây như hoạt hoạ vẽ tay. Code chỉ gọi FX.play().
Chạy lại sau khi sửa: python tools/gen_fx_scenes.py
"""
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "scenes" / "fx"
PX = 0.036  # mét / pixel thế giới
SQUARE, BLOB, SHARD, BUBBLE = 0, 1, 2, 3

E = {  # Endesga 32
    "white": "ffffff", "mist": "c0cbdc", "slate": "8b9bb4", "steel": "5a6988", "ink": "3a4466",
    "night": "262b44", "char": "3e2731", "red": "e43b44", "blood": "a22633", "rust": "be4a2f",
    "orange": "f77622", "amber": "feae34", "yellow": "fee761", "lime": "63c74d", "green": "3e8948",
    "pink": "f6757a", "plum": "b55088", "grape": "68386c", "peach": "e8b796", "cream": "ead4aa",
    "cyan": "2ce8f5", "sky": "0099db", "navy": "124e89",
}


def col(name, a=1.0):
    h = E[name]
    r, g, b = (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
    return f"Color({r:.3f}, {g:.3f}, {b:.3f}, {a})"


class Scene:
    def __init__(self, name, length):
        self.name, self.length = name, length
        self.subs, self.nodes, self.tracks = [], [], []
        self.n = 0

    def sub(self, typ, body):
        self.n += 1
        sid = f"{typ}_{self.n}"
        self.subs.append(f'[sub_resource type="{typ}" id="{sid}"]\n{body}\n')
        return sid

    def gradient(self, stops):
        offs = ", ".join(f"{o}" for o, _ in stops)
        cols = ", ".join(c.replace("Color(", "").replace(")", "") for _, c in stops)
        g = self.sub("Gradient", f"interpolation_mode = 1\n"
                     f"offsets = PackedFloat32Array({offs})\ncolors = PackedColorArray({cols})")
        return self.sub("GradientTexture1D", f'gradient = SubResource("{g}")\nwidth = 64')

    def particles(self, node, *, amount, life, pos=(0, 0.5, 0), shape="point", extents=(0, 0, 0),
                  radius=0.0, inner=0.0, direction=(0, 1, 0), spread=45.0, vel=(2.0, 3.0),
                  gravity=(0, -9.8, 0), damping=(0.0, 0.0), px=2, form=SQUARE, colors=("white",),
                  ramp=(("white", 0.0),), erode=0.8, core=None, rim="night", explosive=1.0, fps=12):
        init = self.gradient([(round(i / len(colors), 3), col(c)) for i, c in enumerate(colors)])
        over = self.gradient([(o, col(c)) for c, o in ramp])
        shp = {"point": 0, "sphere": 1, "box": 3, "ring": 6}[shape]
        extra = ""
        if shape == "box":
            extra = f"emission_box_extents = Vector3({extents[0]}, {extents[1]}, {extents[2]})\n"
        elif shape == "sphere":
            extra = f"emission_sphere_radius = {radius}\n"
        elif shape == "ring":
            extra = (f"emission_ring_axis = Vector3(0, 1, 0)\nemission_ring_height = 0.05\n"
                     f"emission_ring_radius = {radius}\nemission_ring_inner_radius = {inner}\n")
        pm = self.sub("ParticleProcessMaterial",
                      f"emission_shape = {shp}\n{extra}"
                      f"direction = Vector3({direction[0]}, {direction[1]}, {direction[2]})\n"
                      f"spread = {spread}\ninitial_velocity_min = {vel[0]}\ninitial_velocity_max = {vel[1]}\n"
                      f"gravity = Vector3({gravity[0]}, {gravity[1]}, {gravity[2]})\n"
                      f"damping_min = {damping[0]}\ndamping_max = {damping[1]}\n"
                      f'color_ramp = SubResource("{over}")\ncolor_initial_ramp = SubResource("{init}")')
        mat = self.sub("ShaderMaterial",
                       'shader = ExtResource("cell")\n'
                       f"shader_parameter/shape = {form}\nshader_parameter/cells = {float(px)}\n"
                       f"shader_parameter/erode = {erode}\n"
                       f"shader_parameter/core_color = {col(core or 'white')}\n"
                       f"shader_parameter/core_amt = {1.0 if core else 0.0}\n"
                       f"shader_parameter/rim_color = {col(rim or 'night')}\n"
                       f"shader_parameter/rim_amt = {1.0 if rim else 0.0}")
        mesh = self.sub("QuadMesh", f'material = SubResource("{mat}")\nsize = Vector2({px * PX:.4f}, {px * PX:.4f})')
        self.nodes.append(
            f'[node name="{node}" type="GPUParticles3D" parent="."]\n'
            f"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {pos[0]}, {pos[1]}, {pos[2]})\n"
            f"cast_shadow = 0\nemitting = true\namount = {amount}\nlifetime = {life}\none_shot = true\n"
            f"explosiveness = {explosive}\nfixed_fps = {fps}\ninterpolate = false\n"
            f"visibility_aabb = AABB(-4, -2, -6, 8, 6, 12)\n"
            f'process_material = SubResource("{pm}")\ndraw_pass_1 = SubResource("{mesh}")\n')

    def streaks(self, node, *, amount, life, pos, direction, spread, vel, damping, colors, ramp,
                w_px=2, len_px=12, end_len=0.15):
        """tia kéo dài theo vận tốc (shaders/fx_streak.gdshader)"""
        init = self.gradient([(round(i / len(colors), 3), col(c)) for i, c in enumerate(colors)])
        over = self.gradient([(o, col(c)) for c, o in ramp])
        pm = self.sub("ParticleProcessMaterial",
                      "particle_flag_align_y = true\n"
                      f"direction = Vector3({direction[0]}, {direction[1]}, {direction[2]})\n"
                      f"spread = {spread}\ninitial_velocity_min = {vel[0]}\ninitial_velocity_max = {vel[1]}\n"
                      f"gravity = Vector3(0, 0, 0)\ndamping_min = {damping[0]}\ndamping_max = {damping[1]}\n"
                      f'color_ramp = SubResource("{over}")\ncolor_initial_ramp = SubResource("{init}")')
        mat = self.sub("ShaderMaterial", 'shader = ExtResource("streak")\n'
                       f"shader_parameter/end_len = {end_len}")
        mesh = self.sub("QuadMesh", f'material = SubResource("{mat}")\n'
                        f"size = Vector2({w_px * PX:.4f}, {len_px * PX:.4f})\n"
                        f"center_offset = Vector3(0, {-len_px * PX / 2:.4f}, 0)")
        self.nodes.append(
            f'[node name="{node}" type="GPUParticles3D" parent="."]\n'
            f"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {pos[0]}, {pos[1]}, {pos[2]})\n"
            f"cast_shadow = 0\nemitting = true\namount = {amount}\nlifetime = {life}\none_shot = true\n"
            f"explosiveness = 1.0\nfixed_fps = 30\ninterpolate = false\n"
            f"visibility_aabb = AABB(-4, -2, -6, 8, 6, 12)\n"
            f'process_material = SubResource("{pm}")\ndraw_pass_1 = SubResource("{mesh}")\n')

    def ring(self, node, *, size=4.0, dur=0.35, a="amber", b="char", arc=1.0, fill=0.0, r0=0.25, r1=0.95):
        mat = self.sub("ShaderMaterial", 'shader = ExtResource("ring")\n'
                       f"shader_parameter/col_a = {col(a)}\nshader_parameter/col_b = {col(b)}\n"
                       f"shader_parameter/arc = {arc}\nshader_parameter/fill = {fill}\n"
                       f"shader_parameter/px = {round(size / PX)}\n"
                       f"shader_parameter/r0 = {r0}\nshader_parameter/r1 = {r1}")
        mesh = self.sub("PlaneMesh", f"size = Vector2({size}, {size})")
        self.nodes.append(
            f'[node name="{node}" type="MeshInstance3D" parent="."]\n'
            f"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0.03, 0)\n"
            f'cast_shadow = 0\ninstance_shader_parameters/t = 0.0\nmesh = SubResource("{mesh}")\n'
            f'material_override = SubResource("{mat}")\n')
        steps = max(2, round(dur * 12))   # bước 1/12 giây
        times = ", ".join(f"{dur * k / steps:.4f}" for k in range(steps + 1))
        vals = ", ".join(f"{k / steps:.4f}" for k in range(steps + 1))
        self.tracks.append((f"{node}:instance_shader_parameters/t", times, vals, steps + 1))

    def write(self):
        tr = []
        for i, (path, times, vals, n) in enumerate(self.tracks):
            tr.append(f'tracks/{i}/type = "value"\ntracks/{i}/imported = false\ntracks/{i}/enabled = true\n'
                      f'tracks/{i}/path = NodePath("{path}")\ntracks/{i}/interp = 0\ntracks/{i}/loop_wrap = true\n'
                      f'tracks/{i}/keys = {{\n"times": PackedFloat32Array({times}),\n'
                      f'"transitions": PackedFloat32Array({", ".join(["1"] * n)}),\n'
                      f'"update": 1,\n"values": [{vals}]\n}}\n')
        k = len(self.tracks)
        tr.append(f'tracks/{k}/type = "method"\ntracks/{k}/imported = false\ntracks/{k}/enabled = true\n'
                  f'tracks/{k}/path = NodePath(".")\ntracks/{k}/interp = 1\ntracks/{k}/loop_wrap = true\n'
                  f'tracks/{k}/keys = {{\n"times": PackedFloat32Array({self.length}),\n'
                  f'"transitions": PackedFloat32Array(1),\n"values": [{{"args": [], "method": &"queue_free"}}]\n}}\n')
        anim = self.sub("Animation", f'resource_name = "play"\nlength = {self.length}\n' + "".join(tr))
        lib = self.sub("AnimationLibrary", f'_data = {{\n&"play": SubResource("{anim}")\n}}')
        head = ('[gd_scene format=3]\n\n'
                '[ext_resource type="Shader" path="res://shaders/fx_cell.gdshader" id="cell"]\n'
                '[ext_resource type="Shader" path="res://shaders/fx_ring.gdshader" id="ring"]\n'
                '[ext_resource type="Shader" path="res://shaders/fx_streak.gdshader" id="streak"]\n\n')
        body = (f'[node name="{self.name}" type="Node3D"]\n\n' + "\n".join(self.nodes) +
                f'\n[node name="Anim" type="AnimationPlayer" parent="."]\n'
                f'libraries = {{\n&"": SubResource("{lib}")\n}}\nautoplay = &"play"\n')
        (OUT / f"{self.name}.tscn").write_text(head + "\n".join(self.subs) + "\n" + body, encoding="utf-8", newline="\n")


# ---- mẫu dùng lại
FIRE_RAMP = (("yellow", 0.0), ("amber", 0.2), ("orange", 0.4), ("red", 0.6), ("char", 0.8))


def flames(s, node, *, amount=14, pos=(0, 0.15, 0), shape="sphere", radius=0.4, inner=0.0, px=9,
           life=0.6, vel=(1.2, 2.2), ramp=FIRE_RAMP, core="white", rim="char", explosive=0.7):
    s.particles(node, amount=amount, life=life, pos=pos, shape=shape, radius=radius, inner=inner,
                spread=12, vel=vel, gravity=(0, 1.5, 0), damping=(1.0, 2.0), px=px, form=BLOB,
                colors=("white",), ramp=ramp, erode=1.0, core=core, rim=rim, explosive=explosive)


def smoke(s, node, *, amount=8, pos=(0, 0.5, 0), radius=0.4, px=12, life=0.9, tone=("mist", "slate", "steel")):
    s.particles(node, amount=amount, life=life, pos=pos, shape="sphere", radius=radius, spread=25,
                vel=(0.4, 0.9), gravity=(0, 0.8, 0), damping=(1.0, 2.0), px=px, form=BLOB,
                colors=("white",), ramp=((tone[0], 0.0), (tone[1], 0.4), (tone[2], 0.7)), erode=1.0,
                rim=None, explosive=0.6)


def drops(s, node, colors, *, amount=12, pos=(0, 0.45, 0), vel=(2.5, 4.2), spread=55, px=4, rim="night"):
    s.particles(node, amount=amount, life=0.55, pos=pos, spread=spread, vel=vel, gravity=(0, -12, 0),
                px=px, form=BLOB, colors=colors, erode=0.6, rim=rim)


def sparks(s, node, colors, *, amount=10, pos=(0, 0.6, 0), vel=(4.0, 7.0), life=0.22, spread=180,
           direction=(0, 1, 0), gravity=(0, -4, 0)):
    s.particles(node, amount=amount, life=life, pos=pos, direction=direction, spread=spread, vel=vel,
                gravity=gravity, px=2, form=SQUARE, colors=colors, rim=None)


def shards(s, node, colors, *, amount=10, px=6, vel=(3.0, 5.5), rim="ink", pos=(0, 0.5, 0)):
    s.particles(node, amount=amount, life=0.5, pos=pos, spread=70, vel=vel, gravity=(0, -13, 0),
                px=px, form=SHARD, colors=colors, erode=0.7, rim=rim)


def bubbles(s, node, colors, *, amount=10, px=7, radius=0.6, shape="sphere", inner=0.0, pos=(0, 0.3, 0),
            life=0.9, vel=(0.4, 1.0)):
    s.particles(node, amount=amount, life=life, pos=pos, shape=shape, radius=radius, inner=inner, spread=20,
                vel=vel, gravity=(0, 0.5, 0), damping=(0.5, 1.0), px=px, form=BUBBLE, colors=colors,
                explosive=0.6)


def build():
    # --- quái chết: mảnh vụn theo màu loại quái (FX.play tint) + bụi
    s = Scene("dissolve_cells", 0.65)
    s.particles("Bits", amount=10, life=0.55, pos=(0, 0.5, 0), shape="box", extents=(0.25, 0.3, 0.05),
                spread=70, vel=(1.5, 3.2), gravity=(0, -12, 0), px=4, form=BLOB, colors=("white", "mist"),
                erode=0.7, rim="char")
    smoke(s, "Dust", amount=4, pos=(0, 0.3, 0), px=10, life=0.5, tone=("mist", "slate", "steel"))
    s.write()

    # --- Cleaver: thịt vuông văng + vụn thép
    s = Scene("cleaver_chunks", 0.55)
    s.particles("Chunks", amount=7, life=0.5, pos=(0, 0.5, -0.4), direction=(0, 0.7, -1), spread=35,
                vel=(3.0, 5.0), gravity=(0, -14, 0), px=5, form=SHARD, colors=("red", "pink", "red"),
                erode=0.5, core="cream", rim="blood")
    sparks(s, "Nicks", ("white", "mist"), amount=6, pos=(0, 0.6, -0.4), direction=(0, 0.2, -1), spread=60,
           vel=(5.0, 8.0), life=0.15, gravity=(0, 0, 0))
    s.write()

    # --- Iron Pan: nửa vòng lửa phía trước, lưỡi lửa liếm lên
    s = Scene("pan_sweep", 0.6)
    s.ring("Sweep", size=4.4, dur=0.3, a="orange", b="char", arc=0.5, r0=0.35, r1=0.85)
    flames(s, "Flames", amount=12, pos=(0, 0.15, -1.1), shape="box", radius=0, px=8, life=0.45)
    s.nodes[-1] = s.nodes[-1].replace("emitting = true", "emitting = true")
    s.write()

    # --- Grill Spear: than đỏ dọc đường đâm, khói mỏng
    s = Scene("spear_thrust", 0.6)
    s.particles("Coals", amount=16, life=0.45, pos=(0, 0.55, -2.4), shape="box", extents=(0.05, 0.04, 2.0),
                spread=30, vel=(0.2, 0.6), gravity=(0, 0.8, 0), px=4, form=BLOB,
                colors=("white",), ramp=(("yellow", 0.0), ("orange", 0.25), ("red", 0.5), ("char", 0.75)),
                erode=1.0, rim=None)
    sparks(s, "Tip", ("yellow", "amber"), amount=7, pos=(0, 0.55, -4.5), direction=(0, 0.3, -1), spread=60,
           vel=(2.0, 4.0), life=0.25)
    s.write()

    # --- 6 vị
    s = Scene("flavor_boom", 0.9)
    s.ring("Blast", size=4.0, dur=0.25, a="amber", b="rust", r0=0.15, r1=0.8)
    flames(s, "Fire", amount=8, pos=(0, 0.3, 0), radius=0.3, px=12, life=0.4, vel=(0.5, 1.2), explosive=1.0)
    s.particles("Confetti", amount=18, life=0.85, pos=(0, 0.5, 0), spread=65, vel=(3.5, 6.0),
                gravity=(0, -6, 0), damping=(2.0, 3.0), px=3, form=SQUARE,
                colors=("orange", "amber", "yellow", "white", "red"), rim=None)
    s.write()

    s = Scene("flavor_spicy", 0.85)
    flames(s, "Flames", amount=14, pos=(0, 0.1, 0), radius=0.4, px=10, life=0.7, vel=(1.5, 2.6))
    sparks(s, "Embers", ("amber", "orange"), amount=6, vel=(1.5, 3.0), life=0.6, spread=25, gravity=(0, 1.5, 0))
    s.write()

    s = Scene("flavor_sweet", 1.1)
    bubbles(s, "Bubbles", ("pink", "white", "peach"), amount=9, px=8, life=1.0)
    sparks(s, "Glints", ("white", "yellow"), amount=6, pos=(0, 0.8, 0), vel=(0.3, 0.8), life=0.5, gravity=(0, 0, 0))
    s.write()

    s = Scene("flavor_sour", 0.9)
    s.ring("Pool", size=2.4, dur=0.4, a="lime", b="green", fill=1.0, r0=0.2, r1=0.7)
    drops(s, "Drops", ("lime", "yellow", "lime"), amount=12, px=5, rim="green")
    s.write()

    s = Scene("flavor_umami", 1.0)
    s.ring("Wave", size=5.0, dur=0.45, a="cream", b="steel", r0=0.1, r1=0.95)
    bubbles(s, "Foam", ("cream", "white", "mist"), amount=10, px=7, shape="ring", radius=1.0, inner=0.6,
            pos=(0, 0.15, 0))
    s.write()

    s = Scene("flavor_shock", 0.45)
    s.ring("Flash", size=3.2, dur=0.17, a="yellow", b="white", r0=0.2, r1=0.9)
    sparks(s, "Sparks", ("yellow", "white", "cyan", "yellow"), amount=16, vel=(5.0, 8.0), gravity=(0, 0, 0))
    s.write()

    # ===== mỗi hiệu ứng một hình riêng =====
    s = Scene("line_streak", 0.4)   # FX.streak co giãn theo độ dài, nhân màu
    s.particles("Trail", amount=30, life=0.3, pos=(0, 0.5, -2.0), shape="box", extents=(0.04, 0.03, 2.0),
                spread=180, vel=(0.1, 0.4), gravity=(0, 0, 0), px=4, form=BLOB, colors=("white",),
                ramp=(("white", 0.0), ("mist", 0.5)), erode=1.0, rim=None)
    s.write()

    s = Scene("zap_hit", 0.3)
    sparks(s, "Sparks", ("yellow", "white", "yellow", "cyan"), amount=10, vel=(3.0, 6.0), life=0.18, gravity=(0, 0, 0))
    s.write()

    s = Scene("ice_freeze", 0.8)
    s.ring("Frost", size=1.8, dur=0.25, a="cyan", b="white", fill=1.0, r0=0.3, r1=0.8)
    shards(s, "Crystals", ("white", "cyan", "sky"), amount=6, px=6, vel=(0.5, 1.2), rim="navy")
    s.write()
    s = Scene("ice_shatter", 0.6)
    s.ring("Crack", size=2.4, dur=0.17, a="white", b="sky", r0=0.2, r1=0.9)
    shards(s, "Shards", ("white", "cyan", "sky", "mist"), amount=12, px=7, vel=(3.5, 6.0), rim="navy")
    s.write()

    s = Scene("splash_wine", 0.8)
    s.ring("Pool", size=3.0, dur=0.3, a="plum", b="grape", fill=1.0, r0=0.2, r1=0.75)
    drops(s, "Drops", ("plum", "pink", "plum"), amount=14, px=5, rim="grape")
    s.write()

    s = Scene("guard_flash", 0.35)
    s.ring("Ring", size=3.0, dur=0.17, a="white", b="slate", arc=0.5, r0=0.35, r1=0.8)
    sparks(s, "Sparks", ("white", "mist", "yellow"), amount=12, pos=(0, 0.7, 0), vel=(4.0, 7.0), life=0.2,
           gravity=(0, -6, 0))
    s.write()

    s = Scene("caramel_shatter", 0.6)
    shards(s, "Shards", ("amber", "orange", "yellow"), amount=12, px=7, rim="rust")
    s.write()

    s = Scene("broth_splash", 0.7)
    s.ring("Ripple", size=2.8, dur=0.3, a="cream", b="amber", r0=0.2, r1=0.85)
    drops(s, "Drops", ("amber", "cream", "amber"), amount=12, px=5, rim="rust")
    s.write()

    s = Scene("steam_puff", 1.1)
    smoke(s, "Steam", amount=9, pos=(0, 0.4, 0), radius=0.5, px=12, life=1.0, tone=("white", "mist", "slate"))
    s.write()
    s = Scene("boil_bubbles", 1.0)
    bubbles(s, "Bubbles", ("white", "cream"), amount=12, px=6, radius=0.9, pos=(0, 0.1, 0), life=0.8)
    smoke(s, "Steam", amount=5, pos=(0, 0.6, 0), radius=0.6, px=10, life=0.9, tone=("white", "mist", "slate"))
    s.write()

    s = Scene("flour_puff", 0.9)
    s.particles("Flour", amount=12, life=0.8, pos=(0, 0.2, 0), shape="ring", radius=0.6, inner=0.2,
                direction=(0, 0.3, 0), spread=90, vel=(1.5, 3.0), gravity=(0, -0.5, 0), damping=(3.0, 4.0),
                px=11, form=BLOB, colors=("white",), ramp=(("white", 0.0), ("cream", 0.35), ("mist", 0.7)),
                erode=1.0, rim=None, explosive=0.9)
    s.write()

    s = Scene("cream_puff", 1.0)
    s.particles("Cream", amount=10, life=0.7, pos=(0, 0.3, 0), shape="ring", radius=0.8, inner=0.3,
                direction=(0, 0.4, 0), spread=90, vel=(1.5, 2.8), gravity=(0, -2, 0), damping=(2.0, 3.0),
                px=8, form=BLOB, colors=("white", "pink", "white"), erode=0.9, core=None, rim="pink")
    bubbles(s, "Foam", ("white", "pink", "peach"), amount=8, px=7, shape="ring", radius=1.0, inner=0.4)
    s.write()

    s = Scene("fire_ring", 0.8)
    s.ring("Ring", size=4.4, dur=0.3, a="orange", b="char", r0=0.2, r1=0.85)
    flames(s, "Flames", amount=16, shape="ring", radius=1.3, inner=0.7, px=9, life=0.6)
    s.write()
    s = Scene("blue_flame", 0.8)
    flames(s, "Flames", amount=14, radius=0.5, px=10, life=0.6,
           ramp=(("white", 0.0), ("cyan", 0.2), ("sky", 0.45), ("navy", 0.7)), core="white", rim="ink")
    s.write()

    s = Scene("clear_burst", 1.2)
    s.ring("Ring", size=5.0, dur=0.4, a="yellow", b="amber", r0=0.1, r1=0.95)
    s.particles("Confetti", amount=26, life=1.1, pos=(0, 0.6, 0), spread=50, vel=(4.0, 6.5),
                gravity=(0, -5, 0), damping=(2.0, 3.0), px=3, form=SQUARE,
                colors=("yellow", "amber", "white", "cyan", "pink"), rim=None)
    s.write()

    s = Scene("stagger_stars", 1.0)
    s.particles("Stars", amount=6, life=0.9, pos=(0, 1.6, 0), shape="ring", radius=0.8, inner=0.7,
                spread=5, vel=(0.1, 0.3), gravity=(0, 0, 0), px=5, form=SHARD, colors=("yellow", "white"),
                erode=0.0, rim="amber", explosive=0.0)
    s.write()

    # --- bụi đất khi lướt: tung về phía sau và hai bên, sát mặt đất
    s = Scene("dust_kick", 0.7)
    s.particles("Kick", amount=9, life=0.6, pos=(0, 0.12, 0.2), shape="box", extents=(0.25, 0.02, 0.1),
                direction=(0, 0.25, 1), spread=55, vel=(1.8, 3.2), gravity=(0, 0, 0), damping=(5.0, 7.0),
                px=10, form=BLOB, colors=("white",), ramp=(("cream", 0.0), ("mist", 0.35), ("slate", 0.7)),
                erode=1.0, rim=None, explosive=1.0)
    s.write()
    s = Scene("dust_trail", 0.5)
    s.particles("Puff", amount=2, life=0.45, pos=(0, 0.1, 0), shape="box", extents=(0.12, 0.02, 0.12),
                spread=90, vel=(0.2, 0.6), gravity=(0, 0.3, 0), damping=(2.0, 3.0), px=8, form=BLOB,
                colors=("white",), ramp=(("mist", 0.0), ("slate", 0.5)), erode=1.0, rim=None)
    s.write()
    s = Scene("dust_land", 0.7)
    s.particles("Ring", amount=10, life=0.55, pos=(0, 0.1, 0), shape="ring", radius=0.25, inner=0.1,
                direction=(0, 0.1, 0), spread=90, vel=(2.0, 3.0), gravity=(0, 0, 0), damping=(6.0, 8.0),
                px=9, form=BLOB, colors=("white",), ramp=(("cream", 0.0), ("mist", 0.35), ("slate", 0.7)),
                erode=1.0, rim=None)
    s.write()

    # --- chỗ trúng của đòn chém: tia lửa kéo dài văng theo hướng chém (-Z), co thành chấm
    s = Scene("hit_spark", 0.35)
    s.streaks("Sparks", amount=8, life=0.22, pos=(0, 0.6, 0), direction=(0, 0, -1), spread=60,
              vel=(8.0, 12.0), damping=(10.0, 14.0), colors=("white", "yellow", "white"),
              ramp=(("white", 0.0), ("amber", 0.45), ("orange", 0.75)), w_px=1, len_px=16, end_len=0.12)
    s.write()
    # --- vạch tốc độ: vài nét trắng mảnh lao về trước mũi cung
    s = Scene("speed_lines", 0.25)
    s.streaks("Lines", amount=4, life=0.16, pos=(0, 0.5, 0), direction=(0, 0, -1), spread=12,
              vel=(9.0, 13.0), damping=(10.0, 15.0), colors=("white", "mist"), ramp=(("white", 0.0),),
              w_px=1, len_px=22, end_len=0.3)
    s.write()


    # --- Thực Đơn: màn lên món (GDD v3 mục 4). Vòng sóng lớn + cột hạt bốc lên + hạt bung theo vị.
    SERVE = {  # vị: (màu vòng a, b, ramp cột, hạt)
        "spicy": ("orange", "char", (("yellow", 0.0), ("orange", 0.3), ("red", 0.6), ("char", 0.85)), ("orange", "red", "yellow")),
        "boom": ("amber", "rust", (("white", 0.0), ("amber", 0.25), ("orange", 0.55), ("char", 0.8)), ("amber", "orange", "white")),
        "shock": ("yellow", "navy", (("white", 0.0), ("yellow", 0.3), ("cyan", 0.6), ("navy", 0.85)), ("yellow", "white", "cyan")),
        "sweet": ("pink", "plum", (("white", 0.0), ("pink", 0.3), ("plum", 0.65)), ("pink", "white", "peach")),
        "sour": ("lime", "green", (("white", 0.0), ("lime", 0.3), ("green", 0.65)), ("lime", "yellow", "white")),
        "umami": ("cream", "rust", (("white", 0.0), ("cream", 0.3), ("peach", 0.55), ("rust", 0.8)), ("cream", "amber", "peach")),
    }
    for fl, (a, b, ramp, cols) in SERVE.items():
        s = Scene("serve_" + fl, 1.3)
        s.ring("Ring", size=7.5, dur=0.45, a=a, b=b, r0=0.08, r1=0.97)
        s.ring("Inner", size=3.2, dur=0.3, a="white", b=a, r0=0.15, r1=0.9)
        s.particles("Pillar", amount=26, life=0.9, pos=(0, 0.1, 0), shape="ring", radius=0.7, inner=0.2,
                    direction=(0, 1, 0), spread=8, vel=(4.5, 7.5), gravity=(0, -2, 0), damping=(2.0, 3.0),
                    px=7, form=BLOB, colors=("white",), ramp=ramp, erode=1.0, rim=None, explosive=0.85)
        s.particles("Burst", amount=22, life=0.8, pos=(0, 0.4, 0), shape="ring", radius=0.6, inner=0.3,
                    direction=(0, 0.25, 0), spread=90, vel=(5.0, 8.0), gravity=(0, -6, 0), damping=(3.0, 4.0),
                    px=4, form=SHARD, colors=cols, erode=0.4, rim="ink", explosive=1.0)
        s.write()

    # --- Món Vàng: như lên món nhưng vàng, to, nhiều tia
    s = Scene("serve_gold", 1.6)
    s.ring("Ring", size=10.0, dur=0.55, a="yellow", b="amber", r0=0.05, r1=0.98)
    s.ring("Inner", size=4.5, dur=0.35, a="white", b="yellow", r0=0.1, r1=0.9)
    s.particles("Pillar", amount=40, life=1.2, pos=(0, 0.1, 0), shape="ring", radius=0.9, inner=0.2,
                direction=(0, 1, 0), spread=6, vel=(6.0, 10.0), gravity=(0, -2, 0), damping=(1.5, 2.5),
                px=8, form=BLOB, colors=("white",), ramp=(("white", 0.0), ("yellow", 0.25), ("amber", 0.6)),
                erode=1.0, rim=None, explosive=0.9)
    s.streaks("Rays", amount=14, life=0.35, pos=(0, 0.5, 0), direction=(0, 0.1, -1), spread=180,
              vel=(10.0, 15.0), damping=(8.0, 12.0), colors=("white", "yellow"),
              ramp=(("white", 0.0), ("yellow", 0.4), ("amber", 0.75)), w_px=2, len_px=26, end_len=0.2)
    s.write()

    # --- Món Tiệc (hai người lên món cùng lúc, gần nhau): vòng đôi khổng lồ + hạt nhiều màu
    s = Scene("serve_feast", 1.8)
    s.ring("Ring", size=13.0, dur=0.6, a="white", b="amber", r0=0.04, r1=0.98)
    s.ring("Ring2", size=8.0, dur=0.45, a="cyan", b="plum", r0=0.1, r1=0.95)
    s.particles("Pillar", amount=48, life=1.3, pos=(0, 0.1, 0), shape="ring", radius=1.4, inner=0.4,
                direction=(0, 1, 0), spread=10, vel=(6.0, 11.0), gravity=(0, -2, 0), damping=(1.5, 2.5),
                px=8, form=BLOB, colors=("white",), ramp=(("white", 0.0), ("cyan", 0.25), ("pink", 0.5), ("amber", 0.75)),
                erode=1.0, rim=None, explosive=0.9)
    s.particles("Confetti", amount=40, life=1.4, pos=(0, 0.8, 0), spread=70, vel=(6.0, 9.0),
                gravity=(0, -6, 0), damping=(2.0, 3.0), px=4, form=SQUARE,
                colors=("yellow", "amber", "white", "cyan", "pink", "lime"), rim=None)
    s.write()

if __name__ == "__main__":
    build()
    print("ok", len(list(OUT.glob("*.tscn"))))
