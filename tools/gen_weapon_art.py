"""Mô tả hình dáng + câu lệnh vẽ cho 155 vũ khí (tools/gen_weapon_tree.py) để đưa vào Nano Banana.
Mỗi món = dáng gốc của dòng (T4/T3) + chất liệu nguyên tố (T2) + dấu ấn huyền thoại (T1).
Bậc càng cao càng tinh xảo: T4 sắt thô -> T3 thép rèn -> T2 nhuốm nguyên tố -> T1 huyền thoại.
Ra: docs/weapon_art_prompts.md (đọc, chép prompt) + assets/data/weapon_art.json.
Chạy: python tools/gen_weapon_art.py
"""
import json, os, sys

sys.path.insert(0, os.path.dirname(__file__))
from gen_weapon_tree import build, T2_NAME  # noqa: E402

PX = 0.036  # m / pixel trong game: cỡ canvas = chiều dài thật / 0.036, không phóng to

# Dáng gốc: (mô tả tiếng Việt, mô tả tiếng Anh cho prompt, chiều dài thật m)
SHAPE = {
    "Hoanh Dao": ("Đao thẳng một lưỡi, sống dày, mũi vát chéo, chuôi tròn có vòng sắt ở đốc, quấn dây vải xám.",
                  "a straight single-edged dao sabre, thick spine, clipped angled tip, ring pommel, grey cloth-wrapped grip, small disc guard", 0.95),
    "Katana": ("Kiếm cong nhẹ, lưỡi mảnh có đường vân sóng, tsuba tròn, chuôi quấn dây chéo hình thoi.",
               "a slim gently curved katana, wavy hamon line along the edge, round tsuba guard, diamond-pattern wrapped grip", 1.0),
    "Twin Dao": ("Cặp đao ngắn bản rộng, lưỡi cong ra ở mũi, chắn tay hình chữ S, vẽ chéo nhau hình chữ X.",
                 "a pair of short broad butterfly dao blades crossed in an X, blades widen toward the tip, S-shaped knuckle guards", 0.6),
    "Nodachi": ("Đại kiếm cong rất dài, chuôi dài bằng một phần ba lưỡi, tsuba vuông nhỏ.",
                "a very long curved nodachi greatsword, grip one third of the blade length, small square tsuba", 1.6),
    "Greatsword": ("Đại kiếm thẳng hai lưỡi bản to, chắn tay ngang dày, rãnh máu giữa lưỡi, đốc nặng.",
                   "a broad straight double-edged greatsword, thick crossguard, central fuller, heavy pommel", 1.4),
    "Bulwark Blade": ("Đại kiếm lưỡi cực rộng như tấm khiên, mũi bằng, chắn tay bọc kín bàn tay.",
                      "a greatsword with an extremely wide shield-like blade, flat blunt tip, enclosed basket hand guard", 1.4),
    "Berserker Blade": ("Đại kiếm lưỡi răng cưa lởm chởm, mẻ nhiều chỗ, quấn xích quanh chuôi.",
                        "a jagged serrated greatsword with chipped notches along both edges, chain wrapped around the grip", 1.4),
    "Tower Cleaver": ("Đao chặt khổng lồ hình chữ nhật dài, sống thẳng, chuôi dài hai tay, đinh tán dọc sống.",
                      "a giant long rectangular cleaver blade, straight spine with rivets, long two-handed grip", 1.5),
    "Spear": ("Giáo cán dài thẳng, mũi lá liễu, chụp sắt ở gốc mũi, tua vải ngắn.",
              "a long straight spear, leaf-shaped spearhead, iron socket collar, short cloth tassel under the head", 2.0),
    "Harpoon": ("Lao móc: mũi có hai ngạnh ngược, dây thừng cuộn quanh cán và vòng ở đuôi.",
                "a harpoon with a double reverse-barbed head, rope coiled around the shaft ending in a loop at the butt", 1.9),
    "Lance": ("Thương kỵ binh: mũi nhọn dài hình nón, chắn tay hình phễu lớn ở cán.",
              "a cavalry lance, long conical pointed tip, large funnel-shaped vamplate hand guard", 2.1),
    "Glaive": ("Quan đao cán dài: lưỡi to cong như trăng lưỡi liềm ở đầu, gai nhỏ ở sống lưỡi.",
               "a guandao glaive, long pole topped with a big crescent-curved blade, small spike on the blade's back", 2.0),
    "Throwing Knives": ("Ba phi đao lá liễu không chắn tay, đuôi có vòng, xếp hình quạt.",
                        "three leaf-shaped throwing knives fanned out, no guards, ring at each pommel", 0.25),
    "Serpent Knives": ("Ba phi đao lưỡi lượn sóng như rắn (kiểu kris), xếp hình quạt.",
                       "three wavy serpentine kris-style throwing knives fanned out", 0.28),
    "Frost Kunai": ("Ba kunai mũi thoi, cán quấn dây, vòng tròn ở đốc, xếp hình quạt.",
                    "three kunai with diamond blades, cord-wrapped handles and ring pommels, fanned out", 0.25),
    "Chakram": ("Vòng phi tiêu bằng thép, mép ngoài sắc, chỗ cầm bọc vải ở một đoạn trong vòng.",
                "a steel chakram throwing ring, sharp outer edge, cloth-wrapped grip section on the inner rim", 0.3),
    "Alchemist Flasks": ("Bình thuỷ tinh bầu tròn cổ dài, nút bần, dây buộc cổ, chất lỏng bên trong.",
                         "a round-bellied glass alchemy flask with a long neck, cork stopper, cord tied at the neck, liquid inside", 0.22),
    "Apothecary": ("Bình thuốc dẹt hình giọt nước, nắp kim loại có vòng treo, nhãn vải.",
                   "a flat teardrop potion bottle, metal cap with a hanging ring, cloth label band", 0.2),
    "Catalyst": ("Ống nghiệm đôi nối nhau bằng vòng đồng, hai chất lỏng khác màu.",
                 "two linked glass vials joined by brass rings, two different coloured liquids", 0.22),
    "Bombardier": ("Bình gốm tròn như quả bom, ngòi vải ở miệng, đai sắt quấn quanh.",
                   "a round ceramic flask bomb with a cloth fuse in the neck, iron bands around it", 0.22),
}

# Nguyên tố: chất liệu + màu (vi, en)
ELEM = {
    "Fire": ("Lưỡi thép nung đỏ ở mép, vết nứt than hồng chạy dọc, chuôi quấn vải đen.",
             "edge glowing red-orange as if fresh from the forge, ember cracks running along the metal, black wrap"),
    "Frost": ("Lớp băng xanh nhạt bám dọc sống lưỡi, tinh thể băng nhọn mọc ở chắn tay, thép trắng xanh.",
              "pale blue ice crust along the spine, sharp ice crystals growing from the guard, blue-white steel"),
    "Storm": ("Rãnh khắc hình tia sét phát sáng xanh trắng, cuộn dây đồng quấn chuôi.",
              "lightning-shaped engraved grooves glowing blue-white, copper coil wrapped around the grip"),
    "Venom": ("Thép xanh đen, rãnh chứa độc màu lục chảy giọt ở mũi, chắn tay hình nanh.",
              "dark green-black steel, a glowing green toxin groove dripping at the tip, fang-shaped guard"),
    "Blood": ("Thép đỏ thẫm, rãnh máu sâu, dây quấn đỏ, vệt đỏ dọc mép.",
              "deep crimson steel, deep blood groove, red cord wrap, red streak along the edge"),
    "Gale": ("Thép bạc nhẹ, lỗ khoét hình xoáy gió trên lưỡi, dải ruy băng trắng bay ở chuôi.",
             "light silver steel, swirl-shaped wind holes cut through the blade, white ribbon streamers flowing from the grip"),
}
ELEM_FLASK = {
    "Fire": ("Chất lỏng cam đỏ sôi sục, khói lửa bốc ở miệng.", "bubbling red-orange liquid, small flames at the mouth"),
    "Frost": ("Chất lỏng xanh băng, thành bình đóng sương giá.", "icy blue liquid, frost forming on the glass"),
    "Storm": ("Chất lỏng tím xanh có tia điện bên trong, dây đồng quấn.", "violet-blue liquid with tiny sparks inside, copper wire wrap"),
    "Venom": ("Chất lỏng lục sệt, bọt khí, nhãn đầu lâu.", "thick green liquid with bubbles, skull label"),
    "Blood": ("Chất lỏng đỏ thẫm, nút sáp đỏ nhỏ giọt.", "dark crimson liquid, red wax seal dripping"),
    "Gale": ("Chất lỏng trắng xoáy như mây, lông vũ buộc cổ bình.", "swirling white cloudy liquid, a feather tied at the neck"),
}

# Dấu ấn huyền thoại T1 (vi, en)
SIG = {
    "Inferno": ("Lửa thật cháy bùng từ mũi, chắn tay hình ngọn lửa.", "real flames flaring from the tip, flame-shaped guard"),
    "Phoenix": ("Chắn tay hình đôi cánh chim lửa, lông vũ vàng cam ở đốc.", "guard shaped like fiery bird wings, gold-orange feather at the pommel"),
    "Glacier": ("Gai băng lớn mọc chĩa ra dọc lưỡi như sông băng.", "large ice spikes jutting out along the blade like a glacier"),
    "Winter": ("Đốc hình bông tuyết, chuôi quấn lông thú trắng.", "snowflake-shaped pommel, white fur wrapped grip"),
    "Thunder": ("Lưỡi có khấc hình tia sét, đá bão xanh gắn ở đốc toả tia điện.", "lightning-bolt notch in the blade, glowing blue storm stone in the pommel crackling"),
    "Tempest": ("Vòng điện xoáy bao quanh lưỡi, tua rua bay.", "swirling static rings around the blade, flying tassels"),
    "Plague": ("Lọ độc nhỏ gắn vào sống lưỡi, khói lục bốc nhẹ.", "small poison vials set into the spine, faint green mist rising"),
    "Viper": ("Con rắn kim loại quấn quanh chuôi, đốc là đầu rắn há miệng.", "a metal snake coiled around the grip, open-mouthed snake head pommel"),
    "Crimson": ("Mép lưỡi răng cưa đỏ, dải lụa đỏ dài bay ở chuôi.", "red serrated edge, long red silk ribbon flowing from the grip"),
    "Vampire": ("Chắn tay hình cánh dơi, khấc nanh đôi gần mũi.", "bat-wing guard, twin fang notches near the tip"),
    "Cyclone": ("Lưỡi xoắn ốc như mũi khoan gió, gió xoáy quanh mũi.", "blade twisted into a spiral like a wind drill, small whirlwind around the tip"),
    "Skyfall": ("Đá thiên thạch đen gắn ở đốc, vệt sao băng dọc lưỡi.", "black meteorite stone in the pommel, falling-star streak along the blade"),
}
SIG_FLASK = {
    "Inferno": ("Lửa bùng cao khỏi miệng bình.", "a tall flame bursting from the mouth"),
    "Phoenix": ("Lông vũ lửa cắm ở nút, hình chim phượng trên thân.", "a fiery feather in the stopper, phoenix emblem on the body"),
    "Glacier": ("Băng nhọn mọc phủ quanh thân bình.", "sharp ice spikes growing around the flask"),
    "Winter": ("Nút hình bông tuyết, quấn lông thú trắng.", "snowflake-shaped stopper, white fur wrap"),
    "Thunder": ("Tia sét nhỏ phóng ra từ miệng bình.", "small lightning bolts arcing out of the mouth"),
    "Tempest": ("Vòng điện xoáy bao quanh bình.", "swirling static rings around the flask"),
    "Plague": ("Đầu lâu lớn trên thân, khói lục tràn ra.", "large skull on the body, green mist spilling out"),
    "Viper": ("Rắn kim loại quấn quanh bình, đầu rắn là nút.", "a metal snake coiled around it, snake head as the stopper"),
    "Crimson": ("Dải lụa đỏ dài buộc cổ bình.", "a long red silk ribbon tied at the neck"),
    "Vampire": ("Nắp hình cánh dơi, hai nanh nhỏ.", "bat-wing cap with two small fangs"),
    "Cyclone": ("Thân bình xoắn ốc, gió xoáy bên trong.", "spiral-twisted glass with a tiny whirlwind inside"),
    "Skyfall": ("Đá thiên thạch đen làm nút, vệt sao băng trên thân.", "black meteorite stopper, falling-star streak on the glass"),
}

TIER_VI = {4: "Sắt thô, đơn giản, không trang trí.", 3: "Thép rèn tốt, đường nét rõ, hoạ tiết ít.",
           2: "Nhuốm nguyên tố, phát sáng nhẹ ở chi tiết.", 1: "Huyền thoại: tinh xảo, viền vàng nhỏ, phát sáng rõ."}
TIER_EN = {4: "plain rough iron, simple, no ornament", 3: "well-forged steel, clean shapes, minimal ornament",
           2: "infused with its element, subtle glow on details", 1: "legendary, ornate, small gold trim, clear glow"}

STYLE = ("Pixel art game weapon icon, a single item, laid diagonally with the handle at bottom-left and the tip at top-right, "
         "side view, on a plain flat magenta #FF00FF background, crisp 1px dark outline, flat shading with at most 3 tones per colour, "
         "limited palette of about 16 colours, no anti-aliasing, no gradients, no text, no hands, centered with 2px margin.")


ICON = 32  # icon kho đồ / HUD: 32x32 như assets/icons/px/weapon_*.png


def held_px(length_m: float) -> int:
    """Chiều dài hình cầm tay trong thế giới: độ dài thật / 0.036 m/px (vẽ đúng cỡ này, không phóng to)."""
    return int(round(length_m / PX))


def entry(name, tier, shape_key, elem=None, sig=None):
    flask = shape_key in ("Alchemist Flasks", "Apothecary", "Catalyst", "Bombardier")
    vi, en, length = SHAPE[shape_key]
    vi_parts, en_parts = [vi], [en]
    if elem:
        e = (ELEM_FLASK if flask else ELEM)[elem]
        vi_parts.append(e[0]); en_parts.append(e[1])
    if sig:
        s = (SIG_FLASK if flask else SIG)[sig]
        vi_parts.append(s[0]); en_parts.append(s[1])
    vi_parts.append(TIER_VI[tier]); en_parts.append(TIER_EN[tier])
    px = ICON
    prompt = f"{STYLE} Canvas {px}x{px} pixels. The weapon: " + "; ".join(en_parts) + "."
    if flask:
        prompt = prompt.replace("laid diagonally with the handle at bottom-left and the tip at top-right, side view", "standing upright, front view")
    return {"name": name, "tier": tier, "size": px, "held_px": held_px(length), "vi": " ".join(vi_parts), "prompt": prompt}


def main():
    trees, n = build()
    out = []
    for t in trees:
        base = t["t4"]["name"]
        cls = {"class": t["class"], "items": [entry(base, 4, base)]}
        for b in t["t3"]:
            cls["items"].append(entry(b["name"], 3, b["name"]))
            for t2 in b["t2"]:
                cls["items"].append(entry(t2["name"], 2, b["name"], t2["element"]))
                for t1 in t2["t1"]:
                    pre = t1["name"].split(" ")[0]
                    cls["items"].append(entry(t1["name"], 1, b["name"], t2["element"], pre))
        out.append(cls)
    total = sum(len(c["items"]) for c in out)
    os.makedirs("assets/data", exist_ok=True)
    json.dump(out, open("assets/data/weapon_art.json", "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    L = [f"# Mô tả hình dáng vũ khí ({total} món) cho Nano Banana", "",
         "Sinh bởi tools/gen_weapon_art.py từ docs/weapon_tree.md. Mỗi món: dáng của dòng + chất liệu nguyên tố (T2)",
         "+ dấu ấn huyền thoại (T1). Bậc 4 sắt thô -> bậc 1 huyền thoại.", "",
         "## Cách dùng", "",
         "- Chép nguyên dòng **Prompt** vào Nano Banana. Phần đầu prompt (phong cách) giống nhau cho mọi món để cả bộ đồng bộ.",
         "- **Icon** 32x32 như các icon vũ khí hiện có (assets/icons/px/weapon_*.png). Ảnh Nano Banana ra thường to hơn:",
         "  thu nhỏ về 32x32 bằng nearest neighbor rồi khoá bảng màu; không bao giờ phóng to. Nền magenta để tách nền dễ.",
         "- **Cầm tay** = dài bao nhiêu pixel khi nhân vật cầm trong thế giới (chiều dài thật / 0.036 m mỗi pixel).",
         "  Hình cầm tay vẽ riêng ở đúng cỡ đó, không lấy icon phóng to hay thu nhỏ.",
         "- Vẽ bậc 4 và bậc 3 trước, dùng làm ảnh tham chiếu khi vẽ T2 / T1 cùng dòng để giữ dáng.", "",
         "Phong cách chung (đã nằm trong mỗi prompt):", "", f"> {STYLE}", ""]
    for c in out:
        L += [f"## {c['class']}", ""]
        for it in c["items"]:
            L += [f"### {it['name']} (bậc {it['tier']}, icon {it['size']}x{it['size']}, cầm tay dài {it['held_px']} px)", "", it["vi"], "",
                  "```", it["prompt"], "```", ""]
    open("docs/weapon_art_prompts.md", "w", encoding="utf-8").write("\n".join(L))
    print(total, "items")


if __name__ == "__main__":
    main()
