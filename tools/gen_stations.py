"""Trạm làng (thời bộ lạc, không có nhà): ghép từ prop sẵn có -> assets/world/village/sprites/<id>.png (84x84).
Mỗi mục: (file, tâm x, đáy y). Vẽ theo thứ tự danh sách (sau -> trước). 0 gen PixelLab."""
from PIL import Image
D = "assets/world/village/sprites/"
P = D + "deco/"
ST = {
    "kitchen": [(P+"firewood.png", 16, 62), (P+"stone_oven.png", 42, 60), (D+"pots.png", 70, 70),
                (P+"jar.png", 56, 82), (P+"stool.png", 26, 84)],
    "forge":   [(P+"coal.png", 22, 60), (P+"firewood.png", 64, 58), (D+"torch.png", 78, 72),
                (P+"anvil.png", 44, 78), (P+"water_bucket.png", 16, 84)],
    "pantry":  [(P+"flour_sacks.png", 38, 56), (P+"hay_bale.png", 66, 62), (D+"barrel.png", 14, 68),
                (P+"jar.png", 50, 80), (P+"sack.png", 28, 84), (D+"crates.png", 68, 84)],
    "market":  [(P+"banner.png", 12, 62), (P+"table.png", 42, 68), (P+"veg_basket.png", 34, 50),
                (P+"apple_basket.png", 52, 50), (P+"produce_cart.png", 66, 83), (P+"pumpkins.png", 22, 84)],
}
for sid, items in ST.items():
    cv = Image.new("RGBA", (84, 84))
    for f, cx, by in items:   # thứ tự trong danh sách = thứ tự vẽ
        im = Image.open(f).convert("RGBA")
        im = im.crop(im.getbbox())
        cv.alpha_composite(im, (max(0, min(84 - im.width, cx - im.width // 2)), max(0, by - im.height)))
    cv.save(D + sid + ".png")
    cv.resize((336, 336), Image.NEAREST).save("art_src/stations/%s_x4.png" % sid)
print("ok")
