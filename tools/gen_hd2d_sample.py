"""Sinh scenes/hd2d/cottage.tscn (nhà 3D texture pixel) và scenes/hd2d/sample.tscn (cảnh mẫu HD-2D).
Kết quả là .tscn tĩnh: mở trong editor kéo thả / chỉnh như thường. python -I tools/gen_hd2d_sample.py
"""
import math, os

ROOT = os.path.join(os.path.dirname(__file__), "..")
os.makedirs(os.path.join(ROOT, "scenes", "hd2d"), exist_ok=True)
T = "res://assets/world/textures/hd2d/%s.png"
TILE = 1.0 / 1.152   # 32px * 0.036


def tf(X, Y, Z, o):
    return "Transform3D(%.5f, %.5f, %.5f, %.5f, %.5f, %.5f, %.5f, %.5f, %.5f, %.3f, %.3f, %.3f)" % (
        X[0], Y[0], Z[0], X[1], Y[1], Z[1], X[2], Y[2], Z[2], o[0], o[1], o[2])


def norm(v):
    l = math.sqrt(sum(c * c for c in v)); return tuple(c / l for c in v)


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


# ---------------- cottage ----------------
W, D, HW, HR, OH = 3.6, 3.0, 2.2, 1.6, 0.3
ext = ['[ext_resource type="Texture2D" path="%s" id="t_%s"]' % (T % n, n) for n in ("plaster", "beam", "thatch", "stone", "door", "window")]
mats = []
for n in ("plaster", "beam", "thatch", "stone"):
    mats.append('[sub_resource type="StandardMaterial3D" id="m_%s"]\nalbedo_texture = ExtResource("t_%s")\ntexture_filter = 0\n'
                'uv1_scale = Vector3(%.4f, %.4f, %.4f)\nuv1_triplanar = true\nuv1_world_triplanar = true\ncull_mode = 2\nroughness = 1.0\n' % (n, n, TILE, TILE, TILE))
for n in ("door", "window"):
    mats.append('[sub_resource type="StandardMaterial3D" id="m_%s"]\nalbedo_texture = ExtResource("t_%s")\ntexture_filter = 0\nroughness = 1.0\n' % (n, n))
meshes = []
nodes = ['[node name="Cottage" type="Node3D"]']


def quad(name, size, mat, t):
    meshes.append('[sub_resource type="QuadMesh" id="q_%s"]\nsize = Vector2(%.3f, %.3f)\nmaterial = SubResource("m_%s")\n' % (name, size[0], size[1], mat))
    nodes.append('[node name="%s" type="MeshInstance3D" parent="."]\ntransform = %s\nmesh = SubResource("q_%s")' % (name, t, name))


def box(name, size, mat, o):
    meshes.append('[sub_resource type="BoxMesh" id="b_%s"]\nsize = Vector3(%.3f, %.3f, %.3f)\nmaterial = SubResource("m_%s")\n' % (name, size[0], size[1], size[2], mat))
    nodes.append('[node name="%s" type="MeshInstance3D" parent="."]\ntransform = %s\nmesh = SubResource("b_%s")' % (name, tf((1, 0, 0), (0, 1, 0), (0, 0, 1), o), name))


I = ((1, 0, 0), (0, 1, 0), (0, 0, 1))
box("Foundation", (W + 0.16, 0.3, D + 0.16), "stone", (0, 0.15, 0))
box("Walls", (W, HW - 0.3, D), "plaster", (0, 0.3 + (HW - 0.3) / 2, 0))
for i, (x, z) in enumerate([(-W / 2, D / 2), (W / 2, D / 2), (-W / 2, -D / 2), (W / 2, -D / 2)]):
    box("Post%d" % i, (0.18, HW - 0.3, 0.18), "beam", (x, 0.3 + (HW - 0.3) / 2, z))
box("BeamFront", (W + 0.1, 0.16, 0.16), "beam", (0, HW - 0.05, D / 2))
box("BeamBack", (W + 0.1, 0.16, 0.16), "beam", (0, HW - 0.05, -D / 2))
# mái: 2 mặt dốc, sống mái theo trục X
dz, dy = D / 2 + OH, HR + 0.12
L = math.hypot(dz, dy)
for name, sgn in (("RoofFront", 1), ("RoofBack", -1)):
    X = (sgn, 0, 0)
    Y = norm((0, dy, -sgn * dz))
    Z = cross(X, Y)
    c = (0, HW - 0.12 + dy / 2, sgn * dz / 2)
    quad(name, (W + 2 * OH, L), "thatch", tf(X, Y, Z, c))
    # mép mái dày (viền tối)
    box(name + "Eave", (W + 2 * OH, 0.1, 0.12), "beam", (0, HW - 0.14, sgn * dz))
box("Ridge", (W + 2 * OH + 0.1, 0.16, 0.2), "beam", (0, HW - 0.12 + dy + 0.02, 0))
# đầu hồi tam giác
for name, x in (("GableL", -W / 2), ("GableR", W / 2)):
    meshes.append('[sub_resource type="PrismMesh" id="p_%s"]\nsize = Vector3(%.3f, %.3f, 0.06)\nmaterial = SubResource("m_plaster")\n' % (name, D, HR))
    nodes.append('[node name="%s" type="MeshInstance3D" parent="."]\ntransform = %s\nmesh = SubResource("p_%s")' % (
        name, tf((0, 0, -1), (0, 1, 0), (1, 0, 0), (x, HW + HR / 2 - 0.02, 0)), name))
box("Chimney", (0.5, 1.4, 0.5), "stone", (W / 2 - 0.7, HW + HR * 0.6, -0.5))
# cửa + cửa sổ (đúng mật độ texel)
quad("Door", (34 * 0.036, 44 * 0.036), "door", tf(*I, (-0.5, 0.3 + 22 * 0.036, D / 2 + 0.02)))
quad("WindowF", (21 * 0.036, 19 * 0.036), "window", tf(*I, (0.85, 1.35, D / 2 + 0.02)))
quad("WindowS", (21 * 0.036, 19 * 0.036), "window", tf((0, 0, -1), (0, 1, 0), (1, 0, 0), (W / 2 + 0.02, 1.35, 0)))
nodes.append('[node name="Smoke" parent="." instance=ExtResource("smoke")]\ntransform = %s' % tf(*I, (W / 2 - 0.7, HW + HR * 0.6 + 0.75, -0.5)))
ext.append('[ext_resource type="PackedScene" path="res://scenes/fx/chimney_smoke.tscn" id="smoke"]')
open(os.path.join(ROOT, "scenes", "hd2d", "cottage.tscn"), "w", encoding="utf-8").write(
    "[gd_scene format=3]\n\n" + "\n".join(ext) + "\n\n" + "\n".join(mats + meshes) + "\n" + "\n\n".join(nodes) + "\n")

# ---------------- cảnh mẫu ----------------
S = []
S.append("""[gd_scene format=3]

[ext_resource type="PackedScene" path="res://scenes/hd2d/cottage.tscn" id="cottage"]
[ext_resource type="Material" path="res://assets/world/materials/village/grass_ground.tres" id="ground"]
[ext_resource type="Shader" path="res://shaders/water_hd2d.gdshader" id="water"]
[ext_resource type="Shader" path="res://shaders/grass_blade.gdshader" id="grass_sh"]
[ext_resource type="Texture2D" path="res://assets/world/textures/hd2d/grass_blade.png" id="blade"]
[ext_resource type="Texture2D" path="res://assets/world/textures/hd2d/sand.png" id="sand"]
[ext_resource type="Script" path="res://scripts/world/grass_field.gd" id="grass_sc"]
[ext_resource type="Script" path="res://scripts/world/sprite_shadows.gd" id="shadows"]
[ext_resource type="PackedScene" path="res://scenes/village/prop.tscn" id="prop"]
[ext_resource type="Texture2D" path="res://assets/world/village/sprites/oak_a.png" id="oak"]
[ext_resource type="Texture2D" path="res://assets/world/village/sprites/pine_b.png" id="pine"]
[ext_resource type="Texture2D" path="res://assets/world/village/sprites/deco/milk_can.png" id="barrel"]
[ext_resource type="Texture2D" path="res://assets/world/village/sprites/barrel.png" id="barrel2"]
[ext_resource type="Texture2D" path="res://assets/world/village/sprites/deco/flower_box.png" id="fbox"]
[ext_resource type="Texture2D" path="res://assets/characters/chef/chef_south-east.png" id="chef"]

[sub_resource type="Environment" id="env"]
background_mode = 1
background_color = Color(0.35, 0.5, 0.35, 1)
ambient_light_source = 2
ambient_light_color = Color(0.62, 0.68, 0.78, 1)
ambient_light_energy = 0.55
tonemap_mode = 3
tonemap_white = 6.0
ssao_enabled = true
ssao_radius = 0.8
ssao_intensity = 1.6
glow_enabled = true
glow_intensity = 0.55
glow_bloom = 0.08
glow_hdr_threshold = 0.9
glow_blend_mode = 1
volumetric_fog_enabled = true
volumetric_fog_density = 0.012
volumetric_fog_albedo = Color(1, 0.92, 0.78, 1)
volumetric_fog_anisotropy = 0.6
adjustment_enabled = true
adjustment_contrast = 1.06
adjustment_saturation = 1.12

[sub_resource type="CameraAttributesPractical" id="cam_attr"]
dof_blur_far_enabled = true
dof_blur_far_distance = 13.0
dof_blur_far_transition = 5.0
dof_blur_near_enabled = true
dof_blur_near_distance = 7.0
dof_blur_near_transition = 2.5
dof_blur_amount = 0.22

[sub_resource type="PlaneMesh" id="ground_mesh"]
size = Vector2(40, 30)

[sub_resource type="ShaderMaterial" id="water_mat"]
shader = ExtResource("water")
shader_parameter/size_m = 8.0

[sub_resource type="PlaneMesh" id="water_mesh"]
size = Vector2(8, 8)
material = SubResource("water_mat")

[sub_resource type="StandardMaterial3D" id="sand_mat"]
albedo_texture = ExtResource("sand")
texture_filter = 0
uv1_scale = Vector3(0.868, 0.868, 0.868)
uv1_triplanar = true
uv1_world_triplanar = true
roughness = 1.0

[sub_resource type="CylinderMesh" id="sand_mesh"]
top_radius = 4.7
bottom_radius = 4.7
height = 0.02
radial_segments = 24
material = SubResource("sand_mat")

[sub_resource type="ShaderMaterial" id="grass_mat"]
shader = ExtResource("grass_sh")
shader_parameter/blade = ExtResource("blade")

[sub_resource type="Gradient" id="dust_grad"]
offsets = PackedFloat32Array(0, 0.3, 0.7, 1)
colors = PackedColorArray(1, 0.95, 0.7, 0, 1, 0.95, 0.7, 1, 1, 0.95, 0.7, 1, 1, 0.95, 0.7, 0)

[sub_resource type="GradientTexture1D" id="dust_gt"]
gradient = SubResource("dust_grad")

[sub_resource type="ParticleProcessMaterial" id="dust_proc"]
emission_shape = 3
emission_box_extents = Vector3(10, 2, 7)
direction = Vector3(1, 0.3, 0)
spread = 60.0
initial_velocity_min = 0.05
initial_velocity_max = 0.2
gravity = Vector3(0, 0.02, 0)
color_ramp = SubResource("dust_gt")

[sub_resource type="StandardMaterial3D" id="dust_mat"]
transparency = 1
shading_mode = 0
vertex_color_use_as_albedo = true
billboard_mode = 3
emission_enabled = true
emission = Color(1, 0.9, 0.6, 1)
emission_energy_multiplier = 2.0

[sub_resource type="QuadMesh" id="dust_mesh"]
size = Vector2(0.05, 0.05)
material = SubResource("dust_mat")

[node name="HD2DSample" type="Node3D"]

[node name="WorldEnvironment" type="WorldEnvironment" parent="."]
environment = SubResource("env")
camera_attributes = SubResource("cam_attr")

[node name="Sun" type="DirectionalLight3D" parent="."]
transform = Transform3D(-0.70711, -0.45452, 0.54168, 0, 0.76604, 0.64279, -0.70711, 0.45452, -0.54168, 0, 8, 0)
light_color = Color(1, 0.9, 0.74, 1)
light_energy = 1.5
light_volumetric_fog_energy = 1.6
shadow_enabled = true
shadow_bias = 0.03
shadow_normal_bias = 1.0
shadow_opacity = 0.85
directional_shadow_mode = 0
directional_shadow_max_distance = 30.0

[node name="Camera3D" type="Camera3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 0.76604, 0.64279, 0, -0.64279, 0.76604, 0, 6.4, 9.0)
fov = 45.0

[node name="Ground" type="MeshInstance3D" parent="."]
material_override = ExtResource("ground")
mesh = SubResource("ground_mesh")

[node name="Sand" type="MeshInstance3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -4.5, 0.01, 1.5)
mesh = SubResource("sand_mesh")

[node name="Pond" type="MeshInstance3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, -4.5, 0.03, 1.5)
mesh = SubResource("water_mesh")

[node name="Cottage" parent="." instance=ExtResource("cottage")]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 2.2, 0, -1.6)

[node name="Grass" type="MultiMeshInstance3D" parent="."]
material_override = SubResource("grass_mat")
script = ExtResource("grass_sc")
area = Vector2(22, 16)
count = 4200
holes = Array[Vector4]([Vector4(-4.5, 1.5, 4.9, 0), Vector4(2.2, -1.6, 2.2, 1.9), Vector4(0.4, 2.0, 0.9, 2.2)])

[node name="Dust" type="GPUParticles3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 1.6, 0)
amount = 60
lifetime = 8.0
preprocess = 8.0
visibility_aabb = AABB(-11, -3, -8, 22, 6, 16)
process_material = SubResource("dust_proc")
draw_pass_1 = SubResource("dust_mesh")

[node name="Chef" type="Sprite3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0.3, 0, 1.6)
offset = Vector2(0, 24)
pixel_size = 0.036
billboard = 1
texture_filter = 0
texture = ExtResource("chef")
hframes = 8
vframes = 7

[node name="SpriteShadows" type="Node" parent="."]
script = ExtResource("shadows")
""")
props = [("oak", 6.4, -3.2), ("pine", -1.2, -4.6), ("oak", 7.4, 1.6), ("pine", -8.6, -3.0), ("barrel", 4.3, -0.4), ("barrel2", 4.0, 0.1), ("fbox", 1.0, 0.0)]
for i, (t, x, z) in enumerate(props):
    S.append('[node name="P%d" parent="." instance=ExtResource("prop")]\ntransform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %.2f, 0, %.2f)\nart = ExtResource("%s")\n' % (i, x, z, t))
open(os.path.join(ROOT, "scenes", "hd2d", "sample.tscn"), "w", encoding="utf-8").write("\n".join(S))
print("ok")
