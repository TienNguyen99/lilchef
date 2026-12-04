"""Sinh cảnh hiệu ứng đợt 1 (docs/vfx_design.md) vào scenes/fx/.

Mỗi cảnh: Node3D gốc + GPUParticles3D (ô pixel, màu bảng Endesga 32, ramp CONSTANT)
+ vòng đất tuỳ chọn + AnimationPlayer tự chạy rồi queue_free. Code chỉ gọi FX.play().
Chạy lại sau khi sửa: python tools/gen_fx_scenes.py
"""
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "scenes" / "fx"
PX = 0.036  # mét / pixel thế giới

E = {  # Endesga 32
    "white": "ffffff", "mist": "c0cbdc", "slate": "8b9bb4", "ink": "3a4466", "night": "262b44",
    "char": "3e2731", "red": "e43b44", "blood": "a22633", "rust": "be4a2f", "orange": "f77622",
    "amber": "feae34", "yellow": "fee761", "lime": "63c74d", "green": "3e8948", "pink": "f6757a",
    "plum": "b55088", "peach": "e8b796", "cream": "ead4aa", "cyan": "2ce8f5", "sky": "0099db",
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

    def gradient(self, stops, constant=True):
        offs = ", ".join(f"{o}" for o, _ in stops)
        cols = ", ".join(c.replace("Color(", "").replace(")", "") for _, c in stops)
        g = self.sub("Gradient", f"interpolation_mode = {1 if constant else 0}\n"
                     f"offsets = PackedFloat32Array({offs})\ncolors = PackedColorArray({cols})")
        return self.sub("GradientTexture1D", f'gradient = SubResource("{g}")\nwidth = 64')

    def particles(self, node, *, amount, life, pos=(0, 0.5, 0), shape="point", extents=(0, 0, 0),
                  radius=0.0, inner=0.0, direction=(0, 1, 0), spread=45.0, vel=(2.0, 3.0),
                  gravity=(0, -9.8, 0), damping=(0.0, 0.0), size_px=(2, 3), colors=("white",),
                  ramp=(("white", 0.0),), fade=0.85, bubble=False, explosive=1.0):
        init = self.gradient([(round(i / len(colors), 3), col(c)) for i, c in enumerate(colors)])
        stops = [(o, col(c)) for c, o in ramp] + [(fade, col("white", 0.0))]
        over = self.gradient(stops)
        shp = {"point": 0, "sphere": 1, "box": 3, "ring": 6}[shape]
        extra = ""
        if shape == "box":
            extra = f"emission_box_extents = Vector3({extents[0]}, {extents[1]}, {extents[2]})\n"
        elif shape == "sphere":
            extra = f"emission_sphere_radius = {radius}\n"
        elif shape == "ring":
            extra = (f"emission_ring_axis = Vector3(0, 1, 0)\nemission_ring_height = 0.05\n"
                     f"emission_ring_radius = {radius}\nemission_ring_inner_radius = {inner}\n")
        s0, s1 = size_px
        pm = self.sub("ParticleProcessMaterial",
                      f"emission_shape = {shp}\n{extra}"
                      f"direction = Vector3({direction[0]}, {direction[1]}, {direction[2]})\n"
                      f"spread = {spread}\ninitial_velocity_min = {vel[0]}\ninitial_velocity_max = {vel[1]}\n"
                      f"gravity = Vector3({gravity[0]}, {gravity[1]}, {gravity[2]})\n"
                      f"damping_min = {damping[0]}\ndamping_max = {damping[1]}\n"
                      f"scale_min = 1.0\nscale_max = {s1 / s0:.3f}\n"
                      f'color_ramp = SubResource("{over}")\ncolor_initial_ramp = SubResource("{init}")')
        mat = self.sub("ShaderMaterial", 'shader = ExtResource("cell")\n'
                       f"shader_parameter/bubble = {1.0 if bubble else 0.0}")
        mesh = self.sub("QuadMesh", f'material = SubResource("{mat}")\nsize = Vector2({s0 * PX:.4f}, {s0 * PX:.4f})')
        self.nodes.append(
            f'[node name="{node}" type="GPUParticles3D" parent="."]\n'
            f"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {pos[0]}, {pos[1]}, {pos[2]})\n"
            f"cast_shadow = 0\nemitting = true\namount = {amount}\nlifetime = {life}\none_shot = true\n"
            f"explosiveness = {explosive}\nfixed_fps = 30\n"
            f"visibility_aabb = AABB(-4, -2, -6, 8, 6, 12)\n"
            f'process_material = SubResource("{pm}")\ndraw_pass_1 = SubResource("{mesh}")\n')

    def ring(self, node, *, size=4.0, dur=0.35, a="amber", b="char", arc=1.0, fill=0.0, r0=0.25, r1=0.95):
        mat = self.sub("ShaderMaterial", 'shader = ExtResource("ring")\n'
                       f"shader_parameter/col_a = {col(a)}\nshader_parameter/col_b = {col(b)}\n"
                       f"shader_parameter/arc = {arc}\nshader_parameter/fill = {fill}\n"
                       f"shader_parameter/px = {round(size / PX / 2)}\n"
                       f"shader_parameter/r0 = {r0}\nshader_parameter/r1 = {r1}")
        mesh = self.sub("PlaneMesh", f"size = Vector2({size}, {size})")
        self.nodes.append(
            f'[node name="{node}" type="MeshInstance3D" parent="."]\n'
            f"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0.03, 0)\n"
            f'cast_shadow = 0\ninstance_shader_parameters/t = 0.0\nmesh = SubResource("{mesh}")\n'
            f'material_override = SubResource("{mat}")\n')
        # bước 1/12 giây kiểu hoạt hoạ pixel (discrete)
        steps = max(2, round(dur * 12))
        times = ", ".join(f"{dur * k / steps:.4f}" for k in range(steps + 1))
        vals = ", ".join(f"{k / steps:.4f}" for k in range(steps + 1))
        self.tracks.append(("value", f"{node}:instance_shader_parameters/t", times, vals, steps + 1))

    def write(self):
        tr = []
        for i, (kind, path, times, vals, n) in enumerate(self.tracks):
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
                '[ext_resource type="Shader" path="res://shaders/fx_ring.gdshader" id="ring"]\n\n')
        body = (f'[node name="{self.name}" type="Node3D"]\n\n' + "\n".join(self.nodes) +
                f'\n[node name="Anim" type="AnimationPlayer" parent="."]\n'
                f'libraries = {{\n&"": SubResource("{lib}")\n}}\nautoplay = &"play"\n')
        (OUT / f"{self.name}.tscn").write_text(head + "\n".join(self.subs) + "\n" + body, encoding="utf-8", newline="\n")


def build():
    # --- quái chết: vỡ ô pixel (màu nhân theo loại quái qua FX.play tint)
    s = Scene("dissolve_cells", 0.65)
    s.particles("Cells", amount=14, life=0.6, pos=(0, 0.55, 0), shape="box", extents=(0.25, 0.3, 0.05),
                spread=70, vel=(1.5, 3.2), gravity=(0, -12, 0), size_px=(2, 3),
                colors=("white", "white", "mist"), ramp=(("white", 0.0), ("slate", 0.6)))
    s.write()

    # --- Cleaver: khối thịt vuông văng ra phía trước + vụn trắng của nhát chém
    s = Scene("cleaver_chunks", 0.55)
    s.particles("Chunks", amount=8, life=0.5, pos=(0, 0.5, -0.4), direction=(0, 0.7, -1), spread=35,
                vel=(3.0, 5.0), gravity=(0, -14, 0), size_px=(3, 4),
                colors=("red", "pink", "cream", "red"), ramp=(("white", 0.0), ("blood", 0.7)))
    s.particles("Nicks", amount=6, life=0.18, pos=(0, 0.6, -0.4), direction=(0, 0.2, -1), spread=60,
                vel=(5.0, 8.0), gravity=(0, 0, 0), size_px=(2, 2), colors=("white",), ramp=(("white", 0.0),))
    s.write()

    # --- Iron Pan: quét nửa vòng lửa cam, mép cháy xém, tàn lửa bay lên
    s = Scene("pan_sweep", 0.6)
    s.ring("Sweep", size=4.4, dur=0.3, a="orange", b="char", arc=0.5, r0=0.35, r1=0.9)
    s.particles("Embers", amount=26, life=0.55, pos=(0, 0.3, -1.1), shape="box", extents=(1.3, 0.15, 0.6),
                spread=25, vel=(0.8, 2.2), gravity=(0, 1.5, 0), size_px=(2, 3),
                colors=("amber", "orange", "red", "yellow"), ramp=(("white", 0.0), ("char", 0.65)))
    s.write()

    # --- Grill Spear: đâm thẳng, vệt than đỏ rồi thành khói
    s = Scene("spear_thrust", 0.55)
    s.particles("Coals", amount=22, life=0.45, pos=(0, 0.55, -2.4), shape="box", extents=(0.06, 0.04, 2.0),
                spread=30, vel=(0.2, 0.7), gravity=(0, 0.9, 0), size_px=(2, 2),
                colors=("rust", "red", "orange"), ramp=(("white", 0.0), ("ink", 0.5)), fade=0.9)
    s.particles("Tip", amount=8, life=0.25, pos=(0, 0.55, -4.5), direction=(0, 0.3, -1), spread=60,
                vel=(2.0, 4.0), gravity=(0, -4, 0), size_px=(2, 2), colors=("yellow", "amber"),
                ramp=(("white", 0.0),))
    s.write()

    # --- 6 vị khi món kích hoạt
    s = Scene("flavor_boom", 0.9)
    s.ring("Blast", size=4.0, dur=0.25, a="amber", b="rust", r0=0.15, r1=0.8)
    s.particles("Confetti", amount=24, life=0.85, pos=(0, 0.5, 0), spread=65, vel=(3.5, 6.0),
                gravity=(0, -6, 0), damping=(2.0, 3.0), size_px=(2, 3),
                colors=("orange", "amber", "yellow", "white", "red"), ramp=(("white", 0.0),))
    s.write()

    s = Scene("flavor_spicy", 0.85)
    s.particles("Flames", amount=26, life=0.7, pos=(0, 0.2, 0), shape="sphere", radius=0.45, spread=15,
                vel=(1.5, 3.0), gravity=(0, 2.0, 0), size_px=(3, 4), colors=("white",),
                ramp=(("yellow", 0.0), ("orange", 0.25), ("red", 0.5), ("char", 0.75)), explosive=0.6)
    s.write()

    s = Scene("flavor_sweet", 1.1)
    s.particles("Bubbles", amount=12, life=1.0, pos=(0, 0.4, 0), shape="sphere", radius=0.6, spread=20,
                vel=(0.5, 1.1), gravity=(0, 0.6, 0), size_px=(4, 6), colors=("pink", "white", "peach"),
                ramp=(("white", 0.0),), fade=0.9, bubble=True, explosive=0.7)
    s.particles("Glints", amount=8, life=0.5, pos=(0, 0.8, 0), shape="sphere", radius=0.7, spread=180,
                vel=(0.3, 0.8), gravity=(0, 0, 0), size_px=(2, 2), colors=("white", "yellow"),
                ramp=(("white", 0.0),))
    s.write()

    s = Scene("flavor_sour", 0.9)
    s.ring("Pool", size=2.4, dur=0.4, a="lime", b="green", fill=1.0, r0=0.2, r1=0.75)
    s.particles("Drops", amount=16, life=0.6, pos=(0, 0.5, 0), spread=50, vel=(3.0, 4.5),
                gravity=(0, -12, 0), size_px=(2, 3), colors=("lime", "yellow", "white", "lime"),
                ramp=(("white", 0.0),))
    s.write()

    s = Scene("flavor_umami", 1.0)
    s.ring("Wave", size=5.0, dur=0.45, a="cream", b="slate", r0=0.1, r1=0.95)
    s.particles("Foam", amount=14, life=0.9, pos=(0, 0.15, 0), shape="ring", radius=1.0, inner=0.6,
                spread=15, vel=(0.4, 0.9), gravity=(0, 0.5, 0), size_px=(3, 5), colors=("cream", "white", "mist"),
                ramp=(("white", 0.0),), fade=0.9, bubble=True, explosive=0.8)
    s.write()

    s = Scene("flavor_shock", 0.45)
    s.ring("Flash", size=3.2, dur=0.17, a="yellow", b="white", r0=0.2, r1=0.9)
    s.particles("Sparks", amount=20, life=0.22, pos=(0, 0.6, 0), spread=180, vel=(5.0, 8.0),
                gravity=(0, 0, 0), size_px=(2, 2), colors=("yellow", "white", "cyan", "yellow"),
                ramp=(("white", 0.0),))
    s.write()

    # ===== mỗi hiệu ứng một hình riêng (thay cho sprite nổ / tia sét dùng chung) =====
    # vệt thẳng dài 4 m dọc -Z, FX.streak() co giãn theo độ dài và nhân màu (dao bay, xiên ném, tiêu, bát...)
    s = Scene("line_streak", 0.4)
    s.particles("Trail", amount=44, life=0.3, pos=(0, 0.5, -2.0), shape="box", extents=(0.04, 0.03, 2.0),
                spread=180, vel=(0.1, 0.4), gravity=(0, 0, 0), size_px=(2, 3), colors=("white",),
                ramp=(("white", 0.0), ("mist", 0.4)), fade=0.8)
    s.write()

    # sét: ô điện vàng trắng ở điểm chạm
    s = Scene("zap_hit", 0.3)
    s.particles("Sparks", amount=10, life=0.18, pos=(0, 0.6, 0), spread=180, vel=(3.0, 6.0),
                gravity=(0, 0, 0), size_px=(2, 2), colors=("yellow", "white", "yellow", "cyan"),
                ramp=(("white", 0.0),))
    s.write()

    # băng: đông cứng (vòng sương + tinh thể bay lên) và vỡ băng (mảnh nhọn văng)
    s = Scene("ice_freeze", 0.8)
    s.ring("Frost", size=1.8, dur=0.25, a="cyan", b="white", fill=1.0, r0=0.3, r1=0.8)
    s.particles("Crystals", amount=10, life=0.7, pos=(0, 0.3, 0), shape="sphere", radius=0.35, spread=20,
                vel=(0.4, 1.0), gravity=(0, 0.3, 0), size_px=(2, 3), colors=("white", "cyan", "sky"),
                ramp=(("white", 0.0),))
    s.write()
    s = Scene("ice_shatter", 0.6)
    s.ring("Crack", size=2.4, dur=0.17, a="white", b="sky", r0=0.2, r1=0.9)
    s.particles("Shards", amount=16, life=0.5, pos=(0, 0.5, 0), spread=70, vel=(3.5, 6.0),
                gravity=(0, -12, 0), size_px=(2, 4), colors=("white", "cyan", "sky", "mist"),
                ramp=(("white", 0.0),))
    s.write()

    # rượu Bình Lắc: giọt tím bắn + vũng tím
    s = Scene("splash_wine", 0.8)
    s.ring("Pool", size=3.0, dur=0.3, a="plum", b="char", fill=1.0, r0=0.2, r1=0.8)
    s.particles("Drops", amount=18, life=0.55, pos=(0, 0.4, 0), spread=55, vel=(2.5, 4.5),
                gravity=(0, -12, 0), size_px=(2, 3), colors=("plum", "pink", "white"), ramp=(("white", 0.0),))
    s.write()

    # Chảo đỡ đòn: vòng thép loé + tia bật ra
    s = Scene("guard_flash", 0.35)
    s.particles("Sparks", amount=12, life=0.2, pos=(0, 0.7, 0), spread=180, vel=(4.0, 7.0),
                gravity=(0, -6, 0), size_px=(2, 2), colors=("white", "mist", "yellow"), ramp=(("white", 0.0),))
    s.write()

    # vỏ đường cháy vỡ (CRACK!): mảnh hổ phách
    s = Scene("caramel_shatter", 0.6)
    s.particles("Shards", amount=14, life=0.5, pos=(0, 0.5, 0), spread=75, vel=(3.0, 5.5),
                gravity=(0, -14, 0), size_px=(3, 4), colors=("amber", "orange", "yellow"),
                ramp=(("white", 0.0), ("rust", 0.6)))
    s.write()

    # nước dùng (lẩu, shabu): giọt vàng kem + gợn
    s = Scene("broth_splash", 0.7)
    s.particles("Drops", amount=14, life=0.5, pos=(0, 0.4, 0), spread=50, vel=(2.0, 3.8),
                gravity=(0, -12, 0), size_px=(2, 3), colors=("amber", "cream", "white"), ramp=(("white", 0.0),))
    s.write()

    # hơi nước (kho, sôi)
    s = Scene("steam_puff", 1.1)
    s.particles("Steam", amount=14, life=1.0, pos=(0, 0.3, 0), shape="sphere", radius=0.6, spread=15,
                vel=(0.6, 1.2), gravity=(0, 0.6, 0), damping=(0.5, 1.0), size_px=(3, 5), colors=("white", "mist"),
                ramp=(("white", 0.0), ("mist", 0.5), ("slate", 0.75)), explosive=0.6)
    s.write()
    s = Scene("boil_bubbles", 1.0)
    s.particles("Bubbles", amount=16, life=0.8, pos=(0, 0.1, 0), shape="sphere", radius=0.9, spread=10,
                vel=(0.4, 1.0), gravity=(0, 0.4, 0), size_px=(3, 4), colors=("white", "cream"),
                ramp=(("white", 0.0),), bubble=True, explosive=0.5)
    s.write()

    # bột (Cán Bột): bụi bột trắng kem bay thấp
    s = Scene("flour_puff", 0.9)
    s.ring("Dust", size=3.6, dur=0.3, a="cream", b="mist", r0=0.15, r1=0.9)
    s.particles("Flour", amount=22, life=0.8, pos=(0, 0.2, 0), shape="ring", radius=0.6, inner=0.2,
                direction=(0, 0.3, 0), spread=90, vel=(1.5, 3.0), gravity=(0, -1, 0), damping=(3.0, 4.0),
                size_px=(2, 4), colors=("white", "cream", "peach"), ramp=(("white", 0.0), ("mist", 0.6)))
    s.write()

    # kem (Phới Lồng, bọt): bong bóng kem trắng hồng
    s = Scene("cream_puff", 1.0)
    s.particles("Foam", amount=18, life=0.85, pos=(0, 0.3, 0), shape="ring", radius=1.0, inner=0.4,
                spread=30, vel=(0.5, 1.2), gravity=(0, 0.3, 0), size_px=(3, 5), colors=("white", "pink", "peach"),
                ramp=(("white", 0.0),), bubble=True, explosive=0.8)
    s.write()

    # lửa: vòng lửa (flambé, vòng lửa, xiên bùng) và lửa xanh (đèn khò)
    s = Scene("fire_ring", 0.8)
    s.ring("Ring", size=4.4, dur=0.3, a="orange", b="char", r0=0.2, r1=0.9)
    s.particles("Flames", amount=28, life=0.6, pos=(0, 0.15, 0), shape="ring", radius=1.3, inner=0.6,
                spread=15, vel=(1.2, 2.6), gravity=(0, 2.0, 0), size_px=(3, 4), colors=("white",),
                ramp=(("yellow", 0.0), ("orange", 0.25), ("red", 0.5), ("char", 0.75)))
    s.write()
    s = Scene("blue_flame", 0.8)
    s.particles("Flames", amount=26, life=0.6, pos=(0, 0.15, 0), shape="sphere", radius=0.7, spread=15,
                vel=(1.5, 3.0), gravity=(0, 2.0, 0), size_px=(3, 4), colors=("white",),
                ramp=(("white", 0.0), ("cyan", 0.25), ("sky", 0.5), ("ink", 0.75)))
    s.write()

    # dọn xong khu: giấy vàng + vòng sáng (ăn mừng, không phải nổ)
    s = Scene("clear_burst", 1.2)
    s.ring("Ring", size=5.0, dur=0.4, a="yellow", b="white", r0=0.1, r1=0.95)
    s.particles("Confetti", amount=30, life=1.1, pos=(0, 0.6, 0), spread=50, vel=(4.0, 6.5),
                gravity=(0, -5, 0), damping=(2.0, 3.0), size_px=(2, 3),
                colors=("yellow", "amber", "white", "cyan", "pink"), ramp=(("white", 0.0),))
    s.write()

    # boss choáng: sao vàng xoay quanh đầu
    s = Scene("stagger_stars", 1.0)
    s.particles("Stars", amount=8, life=0.9, pos=(0, 1.6, 0), shape="ring", radius=0.8, inner=0.7,
                direction=(0, 1, 0), spread=5, vel=(0.1, 0.3), gravity=(0, 0, 0), size_px=(3, 3),
                colors=("yellow", "white"), ramp=(("white", 0.0),), explosive=0.0)
    s.ring("Ring", size=4.0, dur=0.25, a="yellow", b="amber", r0=0.2, r1=0.9)
    s.write()


if __name__ == "__main__":
    build()
    print("ok", sorted(p.name for p in OUT.glob("*.tscn")))
