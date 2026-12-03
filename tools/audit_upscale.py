"""Rà asset bị phóng to (luật: mật độ pixel thế giới 0.036 m/px, không phóng to; cần to thì vẽ lại bằng PixelLab).
Quét .tscn/.tres: Sprite3D/AnimatedSprite3D có pixel_size > 0.036 hoặc transform scale > 1 (kể cả cha là Prop),
QuadMesh có texture mà kích thước > số pixel x 0.036.
    python -I tools/audit_upscale.py
"""
import os, re, math
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..")
DENS = 0.036
TOL = 1.02


def tex_size(res_path):
    p = os.path.join(ROOT, res_path.replace("res://", ""))
    if p.endswith(".png") and os.path.exists(p):
        return Image.open(p).size
    return None


def scale_of(tf):
    m = re.search(r"Transform3D\(([^)]*)\)", tf)
    if not m:
        return 1.0
    v = [float(x) for x in m.group(1).split(",")]
    return max(math.sqrt(v[0] ** 2 + v[3] ** 2 + v[6] ** 2), math.sqrt(v[1] ** 2 + v[4] ** 2 + v[7] ** 2))


hits = []
for dp, dn, fn in os.walk(ROOT):
    if ".godot" in dp or ".git" in dp:
        continue
    for f in fn:
        if not f.endswith((".tscn", ".tres")):
            continue
        path = os.path.join(dp, f)
        s = open(path, encoding="utf-8", errors="ignore").read()
        ext = dict(re.findall(r'\[ext_resource type="Texture2D"[^\]]*path="([^"]+)" id="([^"]+)"\]', s)[::1] and
                   [(i, p) for p, i in re.findall(r'\[ext_resource type="Texture2D"[^\]]*path="([^"]+)" id="([^"]+)"\]', s)])
        blocks = re.split(r"\n(?=\[)", s)
        for b in blocks:
            head = b.split("\n", 1)[0]
            body = b
            name = re.search(r'name="([^"]+)"', head)
            name = name.group(1) if name else head[:40]
            tf = re.search(r"\ntransform = (Transform3D\([^)]*\))", body)
            sc = scale_of(tf.group(1)) if tf else 1.0
            ps = re.search(r"\npixel_size = ([0-9.]+)", body)
            is_sprite = 'type="Sprite3D"' in head or 'type="AnimatedSprite3D"' in head
            if is_sprite and ps and float(ps.group(1)) * sc > DENS * TOL:
                hits.append((path, name, "pixel_size %.4f x scale %.2f" % (float(ps.group(1)), sc)))
            elif (is_sprite or "instance=" in head) and sc > TOL and ("art = " in body or is_sprite):
                hits.append((path, name, "scale %.2f" % sc))
            if 'type="QuadMesh"' in head:
                sz = re.search(r"size = Vector2\(([0-9.]+), ([0-9.]+)\)", body)
                mat = re.search(r'material = SubResource\("([^"]+)"\)', body)
                if sz and mat:
                    mb = re.search(r'\[sub_resource type="[A-Za-z0-9]+" id="%s"\]\n((?:[^\[].*\n?)*)' % re.escape(mat.group(1)), s)
                    if mb and "uv1_triplanar = true" not in mb.group(1):   # texture lặp theo mét = đúng mật độ
                        t = re.search(r'albedo_texture = ExtResource\("([^"]+)"\)', mb.group(1))
                        if t and t.group(1) in ext:
                            ts = tex_size(ext[t.group(1)])
                            hf = re.search(r"particles_anim_h_frames = (\d+)", mb.group(1))
                            w = ts[0] / (int(hf.group(1)) if hf else 1) if ts else 0
                            if ts and float(sz.group(1)) > w * DENS * TOL:
                                hits.append((path, name, "quad %.3f m for %d px (%.2fx) %s" % (float(sz.group(1)), w, float(sz.group(1)) / (w * DENS), ext[t.group(1)])))
for h in hits:
    print(os.path.relpath(h[0], ROOT), "|", h[1], "|", h[2])
print(len(hits), "hits")
