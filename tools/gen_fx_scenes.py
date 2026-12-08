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
    "cyan": "2ce8f5", "sky": "0099db", "navy": "124e89", "forest": "265c42",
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
                  ramp=(("white", 0.0),), erode=0.8, core=None, rim="night", explosive=1.0, fps=12,
                  shadow=False, radial=0.0, tangent=0.0):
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
                      + (f"radial_accel_min = {radial}\nradial_accel_max = {radial}\n" if radial else "")
                      + (f"tangential_accel_min = {tangent}\ntangential_accel_max = {tangent}\n" if tangent else "")
                      + f'color_ramp = SubResource("{over}")\ncolor_initial_ramp = SubResource("{init}")')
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
            f"cast_shadow = {1 if shadow else 0}\nemitting = true\namount = {amount}\nlifetime = {life}\none_shot = true\n"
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
        self.t_track(node, dur)

    def t_track(self, node, dur, delay=0.0):
        """t: 0 -> 1 trong dur sau delay, bước 1/12 giây"""
        steps = max(2, round(dur * 12))
        ts, vs = ([0.0], [0.0]) if delay > 0 else ([], [])
        ts += [delay + dur * k / steps for k in range(steps + 1)]
        vs += [k / steps for k in range(steps + 1)]
        self.tracks.append((f"{node}:instance_shader_parameters/t", ", ".join(f"{x:.4f}" for x in ts),
                            ", ".join(f"{x:.4f}" for x in vs), len(ts)))

    def column(self, node, *, radius, height, dur, pal=("white", "amber", "orange", "red"), twist=0.5, rise=4.0,
               density=0.55, bands=6, shoot=0.2, dome=False, grow0=1.0, delay=0.0, top_cut=None,
               hold=0.0, spin=0.0, top_radius=None):
        """cột xoáy (CylinderMesh) hoặc vòm sóng (SphereMesh tâm ở mặt đất) - shaders/fx_column.gdshader"""
        base = 0.0 if dome else -height / 2
        core, a, sh, b = pal
        mat = self.sub("ShaderMaterial", 'shader = ExtResource("column")\n'
                       f"shader_parameter/col_core = {col(core)}\nshader_parameter/col_a = {col(a)}\n"
                       f"shader_parameter/col_s = {col(sh)}\nshader_parameter/col_b = {col(b)}\nshader_parameter/radius = {radius}\n"
                       f"shader_parameter/height = {height}\nshader_parameter/base = {base}\n"
                       f"shader_parameter/grow0 = {grow0}\nshader_parameter/shoot = {shoot}\n"
                       f"shader_parameter/twist = {twist}\nshader_parameter/rise = {rise}\n"
                       f"shader_parameter/density = {density}\nshader_parameter/bands = {float(bands)}\n"
                       f"shader_parameter/top_cut = {top_cut if top_cut is not None else (0.55 if dome else 1.0)}\n"
                       f"shader_parameter/hold = {hold}\nshader_parameter/spin = {spin}")
        if dome:
            mesh = self.sub("SphereMesh", f"radius = {radius}\nheight = {radius * 2}\nradial_segments = 32\nrings = 12")
            y = 0.0
        else:
            mesh = self.sub("CylinderMesh", f"top_radius = {top_radius or radius}\nbottom_radius = {radius}\nheight = {height}\n"
                            "radial_segments = 32\nrings = 1\ncap_top = false\ncap_bottom = false")
            y = height / 2
        self.nodes.append(
            f'[node name="{node}" type="MeshInstance3D" parent="."]\n'
            f"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, {y}, 0)\n"
            f'cast_shadow = 0\ninstance_shader_parameters/t = 0.0\nmesh = SubResource("{mesh}")\n'
            f'material_override = SubResource("{mat}")\n')
        self.t_track(node, dur, delay)

    def light(self, node, *, color, energy=5.0, rng=7.0, y=1.2, dur=0.5):
        """loé sáng ngắn chiếu nền + quái quanh đó, tắt dần bước 1/12 giây"""
        self.nodes.append(
            f'[node name="{node}" type="OmniLight3D" parent="."]\n'
            f"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, {y}, 0)\n"
            f"light_color = {col(color)}\nlight_energy = {energy}\nomni_range = {rng}\nomni_attenuation = 1.2\n")
        steps = max(2, round(dur * 12))
        ts = [dur * k / steps for k in range(steps + 1)]
        vs = [energy * (1 - k / steps) ** 2 for k in range(steps + 1)]
        self.tracks.append((f"{node}:light_energy", ", ".join(f"{x:.4f}" for x in ts),
                            ", ".join(f"{x:.3f}" for x in vs), len(ts)))

    def stain(self, node, *, size, color, amt=0.55, hold=0.9, dur=2.0):
        """vết cháy / loang nhân màu trên nền, xói mòn sau hold"""
        c = E[color]
        rgb = [(1 - amt) + amt * int(c[i:i + 2], 16) / 255 for i in (0, 2, 4)]
        mat = self.sub("ShaderMaterial", 'shader = ExtResource("stain")\n'
                       f"shader_parameter/stain = Color({rgb[0]:.3f}, {rgb[1]:.3f}, {rgb[2]:.3f}, 1)\n"
                       f"shader_parameter/px = {round(size / PX)}")
        mesh = self.sub("PlaneMesh", f"size = Vector2({size}, {size})")
        self.nodes.append(
            f'[node name="{node}" type="MeshInstance3D" parent="."]\n'
            f"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0.02, 0)\n"
            f'cast_shadow = 0\ninstance_shader_parameters/t = 0.0\nmesh = SubResource("{mesh}")\n'
            f'material_override = SubResource("{mat}")\n')
        self.t_track(node, dur, hold)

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
                '[ext_resource type="Shader" path="res://shaders/fx_streak.gdshader" id="streak"]\n')
        subs = "".join(self.subs)
        for sid in ("column", "stain"):   # chỉ cảnh dùng tới mới nạp
            if f'ExtResource("{sid}")' in subs:
                head += f'[ext_resource type="Shader" path="res://shaders/fx_{sid}.gdshader" id="{sid}"]\n'
        head += "\n"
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

    # --- quái chết theo loài (chơi chồng lên dissolve_cells): mỗi loài vỡ theo chất liệu của nó
    s = Scene("death_juice", 2.2)      # trái cây: nước ép bắn tung, vết loang trên nền, hạt văng
    drops(s, "Juice", ("red", "pink", "red"), amount=16, vel=(2.6, 4.6), spread=70, px=4, rim="blood")
    s.particles("Seeds", amount=4, life=0.5, pos=(0, 0.45, 0), spread=60, vel=(2.0, 3.5), gravity=(0, -13, 0),
                px=3, form=SHARD, colors=("cream",), erode=0.4, rim="char")
    s.ring("Splash", size=1.6, dur=0.25, a="pink", b="blood", r0=0.3, r1=0.95)
    s.stain("Puddle", size=1.4, color="red", amt=0.45, hold=0.7, dur=2.2)
    s.write()

    s = Scene("death_kernel", 0.9)        # bắp: hạt nổ thành bỏng bật cao, vỏ lá xanh rơi, tia vàng
    s.particles("Popcorn", amount=14, life=0.75, pos=(0, 0.5, 0), spread=40, vel=(3.5, 6.0), gravity=(0, -14, 0),
                px=5, form=BLOB, colors=("white", "cream", "white"), erode=0.5, core="white", rim="amber",
                explosive=0.85)
    shards(s, "Husk", ("lime", "green"), amount=4, px=6, vel=(1.5, 3.0), rim="forest")
    sparks(s, "Pop", ("yellow", "amber"), amount=8, pos=(0, 0.5, 0), vel=(3.0, 5.5), life=0.18)
    s.write()

    s = Scene("death_ember", 1.0)       # ớt: bùng lửa nhỏ, tàn lửa bay lên, khói mỏng
    flames(s, "Puff", amount=12, pos=(0, 0.2, 0), radius=0.3, px=8, life=0.5, vel=(1.4, 2.6))
    sparks(s, "Embers", ("yellow", "orange", "red"), amount=10, pos=(0, 0.5, 0), vel=(1.5, 3.5), life=0.6,
           spread=50, gravity=(0, 2.5, 0))
    smoke(s, "Smoke", amount=4, pos=(0, 0.7, 0), px=11, life=0.8, tone=("slate", "steel", "ink"))
    s.write()

    s = Scene("death_spore", 1.4)      # nấm: phụt mây bào tử tím, bào tử lơ lửng bay lên
    smoke(s, "Spores", amount=7, pos=(0, 0.4, 0), radius=0.35, px=12, life=1.1, tone=("plum", "grape", "ink"))
    bubbles(s, "Motes", ("pink", "plum"), amount=10, px=3, radius=0.5, life=1.3, vel=(0.3, 0.8))
    s.ring("Puff", size=1.8, dur=0.35, a="plum", b="grape", r0=0.25, r1=0.9)
    s.write()

    s = Scene("death_leaf", 0.9)        # rau lá: lá xé vụn xoay rơi, nhựa xanh bắn, bụi
    s.particles("Leaves", amount=10, life=0.8, pos=(0, 0.5, 0), spread=70, vel=(1.8, 3.4), gravity=(0, -6, 0),
                damping=(1.0, 2.0), px=5, form=SHARD, colors=("lime", "green", "lime"), erode=0.5, rim="forest")
    drops(s, "Sap", ("lime", "yellow"), amount=8, vel=(2.0, 3.6), px=3, rim="forest")
    smoke(s, "Dust", amount=3, pos=(0, 0.3, 0), px=10, life=0.5, tone=("mist", "slate", "steel"))
    s.write()

    s = Scene("death_fur", 1.0)         # thú: bung túm lông bay lơ lửng, sao choáng nhỏ, bụi (không máu)
    s.particles("Tufts", amount=12, life=0.95, pos=(0, 0.5, 0), spread=80, vel=(1.4, 2.8), gravity=(0, -2.5, 0),
                damping=(1.5, 2.5), px=5, form=BLOB, colors=("cream", "white", "peach"), erode=0.8, rim="char")
    sparks(s, "Stars", ("yellow", "white"), amount=6, pos=(0, 0.8, 0), vel=(1.5, 2.5), life=0.4, spread=70,
           gravity=(0, 1.0, 0))
    smoke(s, "Dust", amount=5, pos=(0, 0.3, 0), px=11, life=0.6, tone=("mist", "slate", "steel"))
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
    # --- trúng đòn (mọi con trúng): tia trắng 1 px toả tròn, rất nhanh + vụn 2 px theo chất liệu
    #     (học Riteborn: hiệu ứng mảnh, sắc, nhiều hạt nhỏ thay vì quả cầu sáng mờ)
    s = Scene("hit_streaks", 0.3)
    s.streaks("Rays", amount=9, life=0.13, pos=(0, 0, 0), direction=(0, 0.2, -1), spread=180,
              vel=(9.0, 14.0), damping=(14.0, 18.0), colors=("white", "white", "yellow"),
              ramp=(("white", 0.0), ("yellow", 0.5), ("amber", 0.8)), w_px=1, len_px=14, end_len=0.1)
    s.write()
    for mat, cols in {"fruit": ("red", "pink", "blood"), "veg": ("lime", "yellow", "green"),
                      "beast": ("cream", "peach", "white")}.items():
        s = Scene("hit_chips_" + mat, 0.6)
        s.particles("Chips", amount=12, life=0.45, pos=(0, 0, 0), shape="sphere", radius=0.12,
                    direction=(0, 1, 0), spread=75, vel=(2.5, 5.0), gravity=(0, -16, 0), px=2, form=SHARD,
                    colors=cols, erode=0.3, rim=None, explosive=1.0)
        s.write()
    # --- vạch tốc độ: vài nét trắng mảnh lao về trước mũi cung
    s = Scene("speed_lines", 0.25)
    s.streaks("Lines", amount=4, life=0.16, pos=(0, 0.5, 0), direction=(0, 0, -1), spread=12,
              vel=(9.0, 13.0), damping=(10.0, 15.0), colors=("white", "mist"), ramp=(("white", 0.0),),
              w_px=1, len_px=22, end_len=0.3)
    s.write()


    # --- Thực Đơn: màn lên món (GDD v3 mục 4), có chiều sâu 3D thật:
    # vòng sóng nền (giữ) + cột xoáy pixel vọt lên + vòm sóng nở + loé sáng OmniLight theo vị
    # + mảnh văng quỹ đạo 3D có trọng lực và đổ bóng + vết cháy/loang mờ dần trên nền.
    SERVE = {  # vị: (vòng a, b, ramp hạt cột, hạt văng, đèn, vết, xoắn, cuộn, sọc)
        "spicy": ("orange", "char", (("yellow", 0.0), ("orange", 0.3), ("red", 0.6), ("char", 0.85)),
                  ("orange", "red", "yellow"), "orange", "night", 0.35, 6.0, 7),
        "boom": ("amber", "rust", (("white", 0.0), ("amber", 0.25), ("orange", 0.55), ("char", 0.8)),
                 ("amber", "orange", "white"), "amber", "night", 0.1, 3.0, 9),
        "shock": ("yellow", "navy", (("white", 0.0), ("yellow", 0.3), ("cyan", 0.6), ("navy", 0.85)),
                  ("yellow", "white", "cyan"), "cyan", "navy", 1.4, 8.0, 4),
        "sweet": ("pink", "plum", (("white", 0.0), ("pink", 0.3), ("plum", 0.65)),
                  ("pink", "white", "peach"), "pink", "plum", 0.8, 3.0, 6),
        "sour": ("lime", "green", (("white", 0.0), ("lime", 0.3), ("green", 0.65)),
                 ("lime", "yellow", "white"), "lime", "green", 0.6, 4.0, 6),
        "umami": ("cream", "rust", (("white", 0.0), ("cream", 0.3), ("peach", 0.55), ("rust", 0.8)),
                  ("cream", "amber", "peach"), "amber", "grape", 0.25, 3.0, 8),
    }
    PAL = {  # cột/vòm: sáng, chính, bóng, viền - cùng họ màu, không nâu
        "spicy": ("yellow", "orange", "red", "blood"), "boom": ("white", "amber", "orange", "red"),
        "shock": ("white", "cyan", "sky", "navy"), "sweet": ("white", "pink", "plum", "grape"),
        "sour": ("yellow", "lime", "green", "forest"), "umami": ("white", "cream", "peach", "plum"),
    }
    for fl, (a, b, ramp, cols, lc, sc, tw, rs, bd) in SERVE.items():
        s = Scene("serve_" + fl, 3.0)
        # không vết loang sẫm (để lại mảng bẩn 3 s), không cột/vòm lưới (nhìn từ trên thành vài tấm phẳng bệt)
        # -> vòng sóng + vành lưỡi lửa pixel bùng ra rồi bốc lên + lõi lửa đứng giữa, theo dải màu của vị
        s.ring("Ring", size=7.5, dur=0.45, a=a, b=b, r0=0.08, r1=0.97)
        s.ring("Inner", size=3.2, dur=0.3, a="white", b=a, r0=0.15, r1=0.9)
        boom = fl == "boom"
        flames(s, "Crown", amount=34, shape="ring", radius=1.6 if boom else 1.3, inner=0.75, px=8, life=0.75,
               vel=(1.6, 3.2), ramp=ramp, core=None, rim=b)
        flames(s, "Core", amount=22, radius=0.45, px=12, life=1.0, vel=(3.0, 5.5), ramp=ramp, core=None, rim=b)
        s.light("Flash", color=lc, energy=7.0 if boom else 5.0, rng=8.0)
        s.particles("Pillar", amount=18, life=0.9, pos=(0, 0.1, 0), shape="ring", radius=0.7, inner=0.2,
                    direction=(0, 1, 0), spread=8, vel=(4.5, 7.5), gravity=(0, -2, 0), damping=(2.0, 3.0),
                    px=7, form=BLOB, colors=("white",), ramp=ramp, erode=1.0, rim=None, explosive=0.85)
        s.particles("Burst", amount=16, life=0.8, pos=(0, 0.4, 0), shape="ring", radius=0.6, inner=0.3,
                    direction=(0, 0.25, 0), spread=90, vel=(5.0, 8.0), gravity=(0, -6, 0), damping=(3.0, 4.0),
                    px=4, form=SHARD, colors=cols, erode=0.4, rim="ink", explosive=1.0)
        s.particles("Chunks", amount=14, life=1.0, pos=(0, 0.5, 0), shape="sphere", radius=0.4,
                    direction=(0, 1, 0), spread=50, vel=(5.0, 8.0), gravity=(0, -18, 0), px=5, form=BLOB,
                    colors=cols, erode=0.35, rim="ink", shadow=True)
        s.write()

    # --- Lốc Xoáy (hai món cùng vị liền nhau): nón xoáy quay tại chỗ ~2.5 s, hút quái vào giữa.
    # Hạt cuốn quanh trục (gia tốc tiếp tuyến + hướng tâm) bay lên, đèn le lói suốt lúc lốc đứng.
    for fl, (a, b, ramp, cols, lc, sc, tw, rs, bd) in SERVE.items():
        s = Scene("whirl_" + fl, 3.0)
        s.stain("Stain", size=5.0, color=sc, amt=0.22, hold=1.8, dur=1.0)
        s.column("Funnel", radius=0.55, top_radius=1.9, height=4.6, dur=2.6, pal=PAL[fl], twist=1.3,
                 rise=14.0, spin=-5.0, bands=bd, density=0.58, shoot=0.06, hold=0.75)
        s.column("Core", radius=0.3, top_radius=0.9, height=3.4, dur=2.5, pal=PAL[fl], twist=1.8,
                 rise=18.0, spin=-7.0, bands=max(3, bd - 2), density=0.5, shoot=0.06, hold=0.75)
        s.light("Glow", color=lc, energy=3.0, rng=7.0, y=1.6, dur=2.6)
        s.particles("Debris", amount=36, life=1.4, pos=(0, 0.2, 0), shape="ring", radius=2.6, inner=1.8,
                    direction=(0, 1, 0), spread=20, vel=(0.5, 1.5), gravity=(0, 2.5, 0), damping=(0.5, 1.0),
                    px=5, form=SHARD, colors=cols, erode=0.4, rim="ink", explosive=0.0, radial=-5.0,
                    tangent=9.0, shadow=True)
        s.particles("Wisps", amount=24, life=1.0, pos=(0, 0.3, 0), shape="ring", radius=0.9, inner=0.4,
                    direction=(0, 1, 0), spread=10, vel=(2.0, 3.5), gravity=(0, 1.0, 0), damping=(0.5, 1.0),
                    px=7, form=BLOB, colors=("white",), ramp=ramp, erode=1.0, rim=None, explosive=0.0,
                    tangent=7.0)
        s.write()

        # Đại Lốc (chuỗi 4-5 món cùng vị): phễu to + cao hơn, sống ~4 s, hạt cuốn rộng hơn
        s = Scene("whirl_" + fl + "_big", 4.4)
        s.stain("Stain", size=7.0, color=sc, amt=0.25, hold=3.0, dur=1.2)
        s.column("Funnel", radius=0.8, top_radius=2.9, height=6.8, dur=4.1, pal=PAL[fl], twist=1.5,
                 rise=22.0, spin=-8.0, bands=bd, density=0.6, shoot=0.05, hold=0.8)
        s.column("Core", radius=0.45, top_radius=1.4, height=5.0, dur=4.0, pal=PAL[fl], twist=2.0,
                 rise=28.0, spin=-11.0, bands=max(3, bd - 2), density=0.52, shoot=0.05, hold=0.8)
        s.column("Base", radius=1.6, top_radius=2.2, height=1.2, dur=4.0, pal=PAL[fl], twist=0.6,
                 rise=10.0, spin=-6.0, bands=bd + 4, density=0.45, shoot=0.05, hold=0.8)
        s.light("Glow", color=lc, energy=4.5, rng=10.0, y=2.0, dur=4.1)
        s.particles("Debris", amount=60, life=1.6, pos=(0, 0.2, 0), shape="ring", radius=3.8, inner=2.6,
                    direction=(0, 1, 0), spread=20, vel=(0.5, 1.5), gravity=(0, 3.0, 0), damping=(0.5, 1.0),
                    px=5, form=SHARD, colors=cols, erode=0.4, rim="ink", explosive=0.0, radial=-6.0,
                    tangent=11.0, shadow=True)
        s.particles("Wisps", amount=36, life=1.2, pos=(0, 0.3, 0), shape="ring", radius=1.3, inner=0.6,
                    direction=(0, 1, 0), spread=10, vel=(2.5, 4.5), gravity=(0, 1.0, 0), damping=(0.5, 1.0),
                    px=8, form=BLOB, colors=("white",), ramp=ramp, erode=1.0, rim=None, explosive=0.0,
                    tangent=9.0)
        s.write()

    # --- Món Vàng: cột vàng cao, vòm to, tia vàng, đèn mạnh
    s = Scene("serve_gold", 3.2)
    s.stain("Stain", size=5.0, color="amber", amt=0.2)
    s.ring("Ring", size=10.0, dur=0.55, a="yellow", b="amber", r0=0.05, r1=0.98)
    s.ring("Inner", size=4.5, dur=0.35, a="white", b="yellow", r0=0.1, r1=0.9)
    s.column("Column", radius=1.05, height=5.0, dur=1.9, hold=0.4, pal=("white", "yellow", "amber", "orange"), twist=0.7, rise=6.0,
             bands=7, density=0.65, shoot=0.15)
    s.column("Dome", radius=3.4, height=3.4, dur=0.45, pal=("white", "yellow", "amber", "orange"), dome=True, grow0=0.35,
             twist=0.0, rise=1.0, bands=12, density=0.34)
    s.light("Flash", color="yellow", energy=8.0, rng=10.0, dur=0.7)
    s.particles("Pillar", amount=30, life=1.2, pos=(0, 0.1, 0), shape="ring", radius=0.9, inner=0.2,
                direction=(0, 1, 0), spread=6, vel=(6.0, 10.0), gravity=(0, -2, 0), damping=(1.5, 2.5),
                px=8, form=BLOB, colors=("white",), ramp=(("white", 0.0), ("yellow", 0.25), ("amber", 0.6)),
                erode=1.0, rim=None, explosive=0.9)
    s.streaks("Rays", amount=14, life=0.35, pos=(0, 0.5, 0), direction=(0, 0.1, -1), spread=180,
              vel=(10.0, 15.0), damping=(8.0, 12.0), colors=("white", "yellow"),
              ramp=(("white", 0.0), ("yellow", 0.4), ("amber", 0.75)), w_px=2, len_px=26, end_len=0.2)
    s.particles("Chunks", amount=20, life=1.1, pos=(0, 0.6, 0), shape="sphere", radius=0.5,
                direction=(0, 1, 0), spread=55, vel=(6.0, 9.0), gravity=(0, -18, 0), px=5, form=SHARD,
                colors=("yellow", "amber", "white"), erode=0.35, rim="ink", shadow=True)
    s.write()

    # --- Món Tiệc (hai người lên món cùng lúc, gần nhau): cột đôi xoắn ngược, vòm khổng lồ, pháo giấy rơi có bóng
    s = Scene("serve_feast", 3.4)
    s.stain("Stain", size=7.0, color="navy", amt=0.22)
    s.ring("Ring", size=13.0, dur=0.6, a="white", b="amber", r0=0.04, r1=0.98)
    s.ring("Ring2", size=8.0, dur=0.45, a="cyan", b="plum", r0=0.1, r1=0.95)
    s.column("Column", radius=1.6, height=6.0, dur=2.1, hold=0.4, pal=("white", "cyan", "sky", "navy"), twist=0.9, rise=6.0,
             bands=6, density=0.6, shoot=0.15)
    s.column("Column2", radius=0.9, height=4.2, dur=1.9, hold=0.4, pal=("yellow", "amber", "orange", "red"), twist=-1.1, rise=7.0,
             bands=5, density=0.6, shoot=0.15)
    s.column("Dome", radius=4.6, height=4.6, dur=0.5, pal=("white", "mist", "cyan", "sky"), dome=True, grow0=0.15,
             twist=0.0, rise=1.0, bands=14, density=0.32)
    s.light("Flash", color="white", energy=8.0, rng=12.0, dur=0.8)
    s.particles("Pillar", amount=36, life=1.3, pos=(0, 0.1, 0), shape="ring", radius=1.4, inner=0.4,
                direction=(0, 1, 0), spread=10, vel=(6.0, 11.0), gravity=(0, -2, 0), damping=(1.5, 2.5),
                px=8, form=BLOB, colors=("white",), ramp=(("white", 0.0), ("cyan", 0.25), ("pink", 0.5), ("amber", 0.75)),
                erode=1.0, rim=None, explosive=0.9)
    s.particles("Confetti", amount=40, life=1.6, pos=(0, 1.0, 0), spread=60, vel=(6.0, 10.0),
                gravity=(0, -9, 0), damping=(1.0, 1.5), px=4, form=SQUARE,
                colors=("yellow", "amber", "white", "cyan", "pink", "lime"), rim=None, shadow=True)
    s.write()

if __name__ == "__main__":
    build()
    print("ok", len(list(OUT.glob("*.tscn"))))
