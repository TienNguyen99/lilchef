// Dữ liệu showcase Lilchef. ID trùng với ID trong code game (nếu đã có trong game).
// status: "ingame" = đã chạy trong bản thử · "design" = mới có trên thiết kế.
window.LILCHEF = (() => {
  const S = "../../assets/sprites/";
  const items = [];
  const add = (o) => items.push(Object.assign({ status: "design", region: "firework_grove", tags: [], links: [], stats: {} }, o));

  // ── Dụng cụ (vũ khí) ─────────────────────────────────────────
  const weapons = [
    ["cleaver", "Cleaver", "Dao Phay", "🔪", "ingame", "Băm nhanh dần khi giữ chuột, tối đa x2 tốc độ. Đủ nhịp thì Băm Nát (Mince) một tràng.", ["chop", "slice"], "sliced", ["skewered", "marinated"], { "Chuỗi Nấu đầu": "4 bước", "Vai trò": "dọn đông" }, "Có sẵn"],
    ["pan", "Iron Pan", "Chảo Gang", "🍳", "ingame", "Nhiệt chảo tăng mỗi nhát; đầy nhiệt thì Đập Chảo. Giữ phím phụ để đỡ và phản đạn.", ["sear", "toss"], "tenderized", ["marinated", "marked"], { "Chuỗi Nấu đầu": "3 bước", "Vai trò": "đỡ đòn, choáng" }, "Có sẵn"],
    ["shaker", "Cocktail Shaker", "Bình Lắc", "🍸", "ingame", "Giữ để lắc tích lực, thả ra ném chai. Chai vỡ để lại vũng rượu.", ["season", "flambe"], "marinated", ["soaked", "marked"], { "Chuỗi Nấu đầu": "4 bước", "Vai trò": "đánh xa, đặt bẫy" }, "Có sẵn"],
    ["spear", "Grill Spear", "Xiên Nướng", "🍢", "ingame", "Đâm xuyên hàng, xâu tối đa 8 con. Phím phụ ném cả xâu đi.", ["skewer", "flambe"], "skewered", ["soaked", "sliced"], { "Chuỗi Nấu đầu": "4 bước", "Vai trò": "gom quái, đánh xa" }, "Lò Rèn cấp 1"],
    ["ladle", "Hotpot Ladle", "Muôi Lẩu", "🥄", "ingame", "Múc vũng nước dùng trên đất (tối đa 3). Đứng trong vũng: chạy nhanh x1.3, hồi máu.", ["simmer", "season"], "soaked", ["sliced", "tenderized"], { "Chuỗi Nấu đầu": "4 bước", "Vai trò": "khống chế, hỗ trợ" }, "Lò Rèn cấp 2"],
    ["sushi", "Sushi Blade", "Dao Sushi", "🍣", "ingame", "Chém theo nhịp 0.5 giây: bấm đúng nhịp = PERFECT x2.2 sát thương. Phím phụ Lướt Thái.", ["slice", "plate"], "marked", ["tenderized", "skewered"], { "Chuỗi Nấu đầu": "5 bước", "Vai trò": "diệt boss, kết liễu" }, "Lò Rèn cấp 3"],
  ];
  for (const [id, name, vi, icon, status, desc, natives, leaves, triggers, stats, unlock] of weapons) {
    add({ id, cat: "weapon", name, vi, icon, status, desc, tags: ["vũ khí", ...natives], stats: Object.assign({ "Mở khoá": unlock }, stats),
      links: [...natives, leaves, ...triggers] });
  }

  // ── Kỹ thuật nấu (mỗi nhát chém là một bước) ─────────────────
  const techs = [
    ["chop", "Chop", "Chặt", "🔪", "Sơ chế", "3 nhát nhanh liên tiếp."],
    ["slice", "Slice", "Thái Lát", "〰", "Sơ chế", "Vệt chém rộng 200°, trúng nhiều con."],
    ["skewer", "Skewer", "Xiên", "🍢", "Sơ chế", "Đâm thẳng xuyên hàng quái, xâu lại."],
    ["sear", "Sear", "Áp Chảo", "🍳", "Nấu", "Đập chảo xuống tạo sóng nhiệt, gây cháy."],
    ["simmer", "Simmer", "Hầm", "♨", "Nấu", "Vòng nước sôi quanh người, làm chậm."],
    ["flambe", "Flambé", "Flambé", "🔥", "Nấu", "Phun lửa hình nón, sát thương lớn."],
    ["toss", "Toss", "Tung Chảo", "🥞", "Nấu", "Hất tung quái lên không, gom quái."],
    ["season", "Season", "Rắc Gia Vị", "🧂", "Nêm", "Rắc bụi vị lên vùng trúng, khuếch đại vị."],
    ["plate", "Plate", "Bày Đĩa", "🍽", "Nêm", "Nhát kết thúc xoay một vòng, chốt món."],
  ];
  for (const [id, name, vi, icon, group, desc] of techs) {
    add({ id, cat: "technique", name, vi, icon, status: "ingame", desc, tags: ["kỹ thuật", group], stats: { "Nhóm": group } });
  }

  // ── Trạng thái để lại trên quái ──────────────────────────────
  const states = [
    ["sliced", "Sliced", "Thái Lát", "🟥", "cleaver", "Mỗi nhát +1 tầng, tối đa 5. Quái hiện vệt đỏ."],
    ["tenderized", "Tenderized", "Dần Mềm", "💫", "pan", "Quái choáng, nhận thêm sát thương."],
    ["skewered", "Skewered", "Xâu Que", "🟧", "spear", "Quái bị xâu trên cây xiên, không bị đẩy lùi."],
    ["soaked", "Soaked", "Ngấm Nước Dùng", "🟦", "ladle", "Quái đứng trong nước dùng: chậm, sẵn sàng cho combo."],
    ["marked", "Marked", "Đánh Dấu Thớ", "🎯", "sushi", "Dấu nhấp nháy: nhận thêm 30% sát thương."],
    ["marinated", "Marinated", "Ướp Rượu", "🍷", "shaker", "Quái thấm rượu, dễ bắt lửa."],
  ];
  for (const [id, name, vi, icon, by, desc] of states) {
    add({ id, cat: "state", name, vi, icon, status: "ingame", desc, tags: ["trạng thái"], stats: { "Do ai để lại": by }, links: [by] });
  }

  // ── Món Chớp Nhoáng: vũ khí B kích nổ trạng thái của vũ khí A ──
  const flash = [
    ["rolled_kebab", "Rolled Kebab", "Thịt Xiên Cuộn", "🍢", "sliced", "spear", "Các lát thịt bay dọc theo cây xiên; mỗi tầng Thái Lát = thêm 1 nhát xuyên hàng."],
    ["shabu", "Shabu-Shabu", "Lẩu Nhúng", "🍲", "sliced", "ladle", "Quái mất máu theo số tầng Thái Lát, đồng đội trong vũng được hồi máu."],
    ["braise", "Slow Braise", "Hầm Nhừ", "🥘", "tenderized", "ladle", "Quái choáng bị hầm nhừ: phá giáp, chậm 60%."],
    ["fillet", "Fillet", "Lọc Phi Lê", "🐟", "tenderized", "sushi", "Kết liễu quái dưới 30% máu, rơi nguyên liệu Tươi Sống."],
    ["kebab_chop", "Kebab Chop", "Cắt Khúc Xiên", "🔪", "skewered", "cleaver", "Một nhát chặt trúng cả xâu 8 con cùng lúc."],
    ["skewer_sashimi", "Skewer Sashimi", "Sashimi Xiên", "🍣", "skewered", "sushi", "Lướt Thái dọc cây xiên, chí mạng chắc chắn từng con."],
    ["hotpot_skewer", "Hotpot Skewer", "Lẩu Xiên Que", "🍡", "soaked", "spear", "Quái ngấm nước bị hút về cây xiên, xâu được 12 con thay vì 8."],
    ["boiling_cocktail", "Boiling Cocktail", "Cocktail Sôi", "🫧", "soaked", "shaker", "Vũng nước dùng sôi, lan rộng gấp đôi, bỏng liên tục."],
    ["tenderize_smash", "Tenderize Smash", "Đập Thớ", "💥", "marked", "pan", "Đập Chảo vào chỗ đánh dấu: chí mạng x3 cả vùng."],
    ["homing_cocktail", "Homing Cocktail", "Cocktail Nhắm Trúng", "🎯", "marked", "shaker", "Chai tự bay vào mọi con bị đánh dấu trong tầm."],
    ["ceviche", "Tossed Ceviche", "Gỏi Trộn", "🥗", "marinated", "cleaver", "Quái ướp bị băm thì văng nước axit, ăn mòn quái xung quanh."],
    ["flambe_burst", "Flambé Burst", "Flambé Bùng", "🔥", "marinated", "pan", "Đập Chảo vào quái ướp: nổ lửa lớn, vệt rượu gần đó bắt lửa dây chuyền."],
  ];
  const owner = Object.fromEntries(states.map((s) => [s[0], s[4]]));
  for (const [id, name, vi, icon, st, trig, desc] of flash) {
    add({ id, cat: "flash", name, vi, icon, status: "ingame", desc, tags: ["combo", owner[st], trig],
      stats: { "Trạng thái": st, "Để lại bởi": owner[st], "Kích nổ bằng": trig }, links: [st, owner[st], trig] });
  }

  // ── Nguyên liệu ──────────────────────────────────────────────
  const ings = [
    ["blast_cherry", "Blast Cherry", "Anh Đào Bùng Nổ", "ingame", "Nổ", 3, "firework_tree", "Cặp anh đào có cuống là ngòi nổ đang cháy. Cắt cuống đúng lúc kim vào vùng xanh.", S + "icon_blast_cherry.png"],
    ["lightning_corn", "Lightning Corn", "Bắp Sấm Sét", "ingame", "Điện", 4, "thunder_corn", "Mỗi hàng hạt là một tụ điện nhỏ. Phải tiếp đất 3 hàng liên tiếp.", S + "icon_lightning_corn.png"],
    ["dragon_chili", "Dragon Chili", "Ớt Hoả Long", "design", "Cay", 3, "Dragon Chili Bush", "Ớt phun lửa khi bị cắn. Rèn nhánh lửa cho mọi vũ khí."],
    ["lullaby_shroom", "Lullaby Shroom", "Nấm Ru Ngủ", "design", "Umami", 2, "Cave Shroom Patch", "Bào tử làm buồn ngủ. Nấu Hầm thì quái ngủ gật."],
    ["swordfish_fillet", "Swordfish Fillet", "Phi Lê Cá Kiếm", "design", "Umami", 4, "Mud Marsh", "Cá kiếm đào hang dưới bùn, lao lên như mũi giáo."],
    ["weeping_onion", "Weeping Onion", "Hành Tím Mít Ướt", "design", "Chua", 2, "Onion Bed", "Khóc to khi bị nhổ, làm cả đàn quái chạy tới."],
    ["ironshell_egg", "Ironshell Egg", "Trứng Thiết Giáp", "design", "Ngọt", 3, "Steelbird Nest", "Vỏ cứng như thép, phải Dần Mềm trước khi đập."],
    ["stinger_honey", "Stinger Honey", "Mật Ong Ngòi Độc", "design", "Ngọt", 3, "Stinger Hive", "Mật ngọt lịm, tổ ong thì không hiền chút nào."],
    ["magma_beef", "Magma Beef", "Thịt Bò Dung Nham", "design", "Cay", 5, "Roaring Magma Bull (boss)", "Nguyên liệu boss. Cần cho món Huyền Thoại và vũ khí T3."],
  ];
  for (const [id, name, vi, status, flavor, danger, src, desc, img] of ings) {
    add({ id, cat: "ingredient", name, vi, icon: "🥕", img, status, desc, tags: ["nguyên liệu", flavor],
      stats: { "Vị": flavor, "Độ nguy hiểm": "★".repeat(danger) + "☆".repeat(5 - danger), "Nguồn": src }, links: src.includes("_") ? [src] : [] });
  }

  // ── Cây nguyên liệu (gặp ngẫu nhiên ở khu sâu) ─────────────────
  add({ id: "firework_tree", cat: "tree", name: "Firework Tree", vi: "Cây Anh Đào Pháo Hoa", icon: "🌸", status: "ingame",
    desc: "Chém 4 nhát thì cây nổ pháo hoa, gây sát thương quái xung quanh, quả văng ra tự bay vào người.",
    tags: ["cây", "thu hoạch"], stats: { "Máu": "4 (Hoàng Kim: 6)", "Rơi": "Blast Cherry", "Gặp từ": "khu độ sâu 2" }, links: ["blast_cherry", "golden_tree"] });
  add({ id: "thunder_corn", cat: "tree", name: "Thunder Corn", vi: "Bụi Bắp Sấm Sét", icon: "🌽", status: "ingame",
    desc: "Chém đủ thì sét đánh xuống 8 con quái gần nhất, bắp văng ra.",
    tags: ["cây", "thu hoạch"], stats: { "Máu": "4 (Hoàng Kim: 6)", "Rơi": "Lightning Corn", "Gặp từ": "khu độ sâu 2" }, links: ["lightning_corn", "golden_tree"] });
  add({ id: "golden_tree", cat: "tree", name: "Golden Tree", vi: "Cây Hoàng Kim", icon: "✨", status: "ingame",
    desc: "Biến thể phát sáng của mọi cây nguyên liệu: nhiều máu hơn, rơi nhiều hơn, cộng nhiều Cảm Hứng và xu hơn.",
    tags: ["cây", "hiếm"], stats: { "Tỉ lệ": "20% số cây", "Gặp từ": "khu độ sâu 4" }, links: ["firework_tree", "thunder_corn"] });

  // ── Quái ─────────────────────────────────────────────────────
  add({ id: "enemy_blast_cherry", cat: "enemy", name: "Blast Cherry", vi: "Anh Đào Bùng Nổ", icon: "🍒", img: S + "icon_blast_cherry.png", status: "ingame",
    desc: "Lính chạy nhanh, đi thành bầy hàng trăm con. Chui từ đất lên.", tags: ["quái", "bầy"], stats: { "Máu": 30, "Tốc độ": 2.5 }, links: ["blast_cherry"] });
  add({ id: "enemy_lightning_corn", cat: "enemy", name: "Lightning Corn", vi: "Bắp Sấm Sét", icon: "🌽", img: S + "icon_lightning_corn.png", status: "ingame",
    desc: "Lính chậm hơn nhưng trâu hơn, đi xen kẽ trong bầy anh đào.", tags: ["quái", "bầy"], stats: { "Máu": 40, "Tốc độ": 1.8 }, links: ["lightning_corn"] });
  add({ id: "elite", cat: "enemy", name: "Elite", vi: "Quái Tinh Anh", icon: "💀", status: "ingame",
    desc: "Quái to x1.7, viền vàng, máu trâu. Xuất hiện ở Tổ Tinh Anh.", tags: ["quái", "tinh anh"], stats: { "Kích thước": "x1.7" }, links: ["elite_nest"] });
  add({ id: "boss_molten_cherry", cat: "enemy", name: "Molten Blast Cherry", vi: "Anh Đào Dung Nham", icon: "👑", status: "ingame",
    desc: "Boss vùng 1. Cứ 3,5 giây đập xuống (vòng đỏ báo trước), cứ 7 giây gọi thêm lính.", tags: ["quái", "boss"],
    stats: { "Kích thước": "x3.2", "Máu": "x55", "Đập": "3.5 s", "Gọi lính": "7 s" }, links: ["boss"] });
  add({ id: "magma_bull", cat: "enemy", name: "Roaring Magma Bull", vi: "Bò Dung Nham Gầm Thét", icon: "🐂", status: "design",
    desc: "Boss lớn của Rừng Pháo Hoa trong bản đầy đủ, rơi Thịt Bò Dung Nham.", tags: ["quái", "boss"], links: ["magma_beef"] });

  // ── Khu trong vùng đất ───────────────────────────────────────
  const areas = [
    ["start", "Trailhead", "Đầu Đường Mòn", "🚩", "Lối vào, không có quái. Chỉ có cây nguyên liệu khi bật chế độ thử."],
    ["hunt", "Hunting Meadow", "Bãi Săn", "⚔", "3 đợt quái hữu hạn, khu càng sâu càng đông (34 + 6 × độ sâu). Dọn xong +12 xu."],
    ["elite", "Elite Nest", "Tổ Tinh Anh", "💀", "Có quái tinh anh to x1.7. Dọn xong +30 xu."],
    ["camp", "Campfire", "Lửa Trại", "🔥", "Hồi 3 tim, sửa Chuỗi Nấu."],
    ["pantry", "Hidden Grove", "Lùm Cây Bí Mật", "🎁", "Một món miễn phí + 15 xu, luôn có 1 cây nguyên liệu."],
    ["boss", "Boss Clearing", "Bãi Boss", "👑", "Khu xa lối vào nhất. Hạ boss: +80 xu, săn xong vùng, về làng."],
  ];
  for (const [id, name, vi, icon, desc] of areas) {
    add({ id: id === "elite" ? "elite_nest" : id, cat: "area", name, vi, icon, status: "ingame", desc, tags: ["khu"], stats: { "ID trong code": id } });
  }

  // ── Nhà trong làng ───────────────────────────────────────────
  const buildings = [
    ["kitchen", "Chef's Kitchen", "Bếp Chính", "🍲", "+1 tim tối đa mỗi cấp", "40 / 90 / 160"],
    ["forge", "Tool Forge", "Lò Rèn", "⚒", "Mỗi cấp mở 1 dụng cụ: Xiên Nướng → Muôi Lẩu → Dao Sushi", "50 / 110 / 180"],
    ["pantry_house", "Pantry", "Kho Lương", "🥫", "Cảm Hứng đầy nhanh hơn 12% mỗi cấp (ra món sớm hơn)", "35 / 80 / 140"],
    ["market", "Spice Market", "Chợ Gia Vị", "🌶", "+20% xu sau mỗi chuyến mỗi cấp", "45 / 100 / 170"],
  ];
  for (const [id, name, vi, icon, desc, cost] of buildings) {
    add({ id, cat: "building", name, vi, icon, status: "ingame", desc, region: "village", tags: ["làng", "xây nhà"],
      stats: { "Giá cấp 1/2/3": cost + " xu", "ID trong code": id === "pantry_house" ? "pantry" : id }, links: id === "forge" ? ["spear", "ladle", "sushi"] : [] });
  }

  // ── Món ăn: 3 món trong bản thử + cây món vùng 1 ───────────────
  const recipes = [
    ["cherry_tart", "Firework Cherry Tart", "Bánh Tart Anh Đào Pháo Hoa", "ingame", "2 Blast Cherry", "Firework Step 45s: mỗi lần lộn né để lại vụ nổ chỉ làm đau quái.", S + "icon_cherry_tart.png", ["blast_cherry"]],
    ["thunder_popcorn", "Thunder Popcorn", "Bỏng Ngô Sấm", "ingame", "2 Lightning Corn", "Thunder Blade 45s: mỗi nhát chém lan sét sang 3 con gần đó.", S + "icon_thunder_popcorn.png", ["lightning_corn"]],
    ["storm_stew", "Storm Hotpot", "Lẩu Bão Tố", "ingame", "2 Blast Cherry + 2 Lightning Corn", "Feast Storm 30s: có cả Firework Step lẫn Thunder Blade, hồi đầy máu.", S + "icon_storm_stew.png", ["blast_cherry", "lightning_corn"]],
  ];
  for (const [id, name, vi, status, ing, desc, img, links] of recipes) {
    add({ id, cat: "dish", name, vi, icon: "🍲", img, status, desc, tags: ["món", "nấu trong ván"], stats: { "Nguyên liệu": ing }, links });
  }
  const tree = [
    ["cherry_pop_salad", "Cherry Pop Salad", "Gỏi Anh Đào Nổ", "T1", "Chop(Cherry) → Season → Plate", "+1 Tim", ["blast_cherry"]],
    ["thunder_popcorn_t1", "Thunder Popcorn", "Bỏng Ngô Sấm", "T1", "Slice(Corn) → Toss(Corn) → Season → Plate", "+5% Chí mạng", ["lightning_corn"]],
    ["dragon_chili_skewer", "Dragon Chili Skewer", "Xiên Ớt Rồng", "T1", "Skewer(Chili) → Sear → Plate", "+8% Tốc độ", ["dragon_chili"]],
    ["lullaby_shroom_soup", "Lullaby Shroom Soup", "Súp Nấm Ru Ngủ", "T1", "Slice(Shroom) → Simmer → Season(Shroom) → Plate", "+6% Đỡ đòn", ["lullaby_shroom"]],
    ["thunderbomb_platter", "Thunderbomb Platter", "Đĩa Bom Sấm", "T2", "Chop(Cherry) → Slice(Corn) → Flambé → Season(Cherry) → Plate", "+10% Sức mạnh", ["cherry_pop_salad", "thunder_popcorn_t1"]],
    ["firecracker_stirfry", "Firecracker Stir-Fry", "Xào Pháo Ớt", "T2", "Chop(Cherry) → Skewer(Chili) → Sear → Season(Chili) → Plate", "+1 Tim", ["cherry_pop_salad", "dragon_chili_skewer"]],
    ["storm_shroom_hotpot", "Storm Shroom Hotpot", "Lẩu Nấm Bão", "T2", "Slice(Corn) → Slice(Shroom) → Simmer → Season(Corn) → Plate", "+5% Chí mạng", ["thunder_popcorn_t1", "lullaby_shroom_soup"]],
    ["dragon_shroom_skewers", "Dragon Shroom Skewers", "Xiên Nấm Rồng", "T2", "Skewer(Chili) → Skewer(Shroom) → Sear → Season → Plate", "+10% Nhanh nhẹn", ["dragon_chili_skewer", "lullaby_shroom_soup"]],
    ["magma_firework_steak", "Magma Firework Steak", "Bít Tết Pháo Hoa Dung Nham", "T3", "Chop(Cherry) → Skewer(Chili) → Sear(Beef) → Flambé → Season(Cherry) → Plate", "+2 Tim, +10% Sức mạnh", ["thunderbomb_platter", "firecracker_stirfry", "magma_beef"]],
    ["roaring_magma_hotpot", "Roaring Magma Hotpot", "Lẩu Dung Nham Gầm Thét", "T3", "Slice(Corn) → Skewer(Shroom) → Simmer(Beef) → Toss → Season(Chili) → Plate", "+15% Tốc độ, +5% Chí mạng", ["storm_shroom_hotpot", "dragon_shroom_skewers", "magma_beef"]],
    ["grove_grand_feast", "Grove Grand Feast", "Đại Tiệc Rừng Pháo Hoa", "T4", "8 bước tiếp sức, cần kỹ thuật gốc của 4 họ vũ khí khác nhau (chỉ co-op)", "+2 Tim, +15% Sức mạnh, +10% Nhanh nhẹn, danh hiệu", ["magma_firework_steak", "roaring_magma_hotpot"]],
  ];
  for (const [id, name, vi, tier, chain, reward, links] of tree) {
    add({ id, cat: "dish", name, vi, icon: { T1: "🥗", T2: "🍛", T3: "🥩", T4: "🎉" }[tier], status: "design", tier,
      desc: "Món trong Cây Món vùng 1. Nấu xong lần đầu thì được thưởng vĩnh viễn.", tags: ["món", "cây món", tier],
      stats: { "Tầng món": tier, "Chuỗi Nấu": chain, "Thưởng vĩnh viễn": reward }, links });
  }

  // ── Cây vũ khí rèn (T1 → T2 → T3) ─────────────────────────────
  const gear = [
    ["cleaver", "Hunter's Cleaver", "Dao Phay Thợ Săn", "T1", "có sẵn", "—"],
    ["cleaver", "Thunder Cleaver", "Dao Phay Sấm", "T2-A", "20 Lightning Corn + 1 Golden", "Thái Lát phóng thêm vòng cung sét"],
    ["cleaver", "Stormbutcher", "Đồ Tể Bão Tố", "T3-A", "T2-A + 3 Abyss Tentacle", "Trọn chuỗi thì sét đánh mọi con đã trúng"],
    ["cleaver", "Ember Cleaver", "Dao Phay Than Hồng", "T2-B", "20 Dragon Chili + 1 Golden", "Chặt gây cháy"],
    ["cleaver", "Volcano Cleaver", "Dao Núi Lửa", "T3-B", "T2-B + 3 Magma Beef", "Nhát chặt để lại vết nứt dung nham"],
    ["pan", "Old Iron Pan", "Chảo Gang Cũ", "T1", "hạ boss vùng 1", "—"],
    ["pan", "Firework Wok", "Chảo Pháo Hoa", "T2-A", "20 Blast Cherry + 1 Golden", "Quái bị Tung Chảo nổ khi rơi xuống"],
    ["pan", "Supernova Wok", "Chảo Siêu Tân Tinh", "T3-A", "T2-A + 3 Magma Beef", "Áp Chảo gọi một thiên thạch nhỏ"],
    ["pan", "Thunder Griddle", "Vỉ Nướng Sấm", "T2-B", "20 Lightning Corn + 1 Golden", "Áp Chảo để lại vùng điện"],
    ["pan", "Gravity Wok", "Chảo Trọng Lực", "T3-B", "T2-B + 3 Abyss Tentacle", "Tung Chảo hút quái cả khu về một điểm"],
    ["spear", "Bamboo Skewer", "Xiên Tre", "T1", "tìm trong vùng 1", "—"],
    ["spear", "Dragon Spit", "Xiên Rồng", "T2-A", "20 Dragon Chili + 1 Golden", "Flambé phun xa gấp đôi"],
    ["spear", "Phoenix Spit", "Xiên Phượng Hoàng", "T3-A", "T2-A + 3 Magma Beef", "Quái chết cháy hoá lửa bay vào quái khác"],
    ["spear", "Harpoon Skewer", "Xiên Lao Móc", "T2-B", "20 Swordfish Fillet + 1 Golden", "Xiên kéo quái về phía mình"],
    ["spear", "Leviathan Harpoon", "Lao Thủy Quái", "T3-B", "T2-B + 3 Abyss Tentacle", "Phóng xuyên cả khu, để lại xoáy nước"],
    ["ladle", "Wooden Ladle", "Muôi Gỗ", "T1", "mua ở Chợ Đen", "—"],
    ["ladle", "Dreamshroom Ladle", "Muôi Nấm Mộng", "T2-A", "20 Lullaby Shroom + 1 Golden", "Hầm làm quái ngủ 2 giây"],
    ["ladle", "Dream Cauldron", "Vạc Giấc Mơ", "T3-A", "T2-A + 3 Abyss Tentacle", "Quái ngủ bị đánh thức thì nổ bào tử"],
    ["ladle", "Honey Ladle", "Muôi Mật Ong", "T2-B", "20 Stinger Honey + 1 Golden", "Rắc Gia Vị hồi máu gấp đôi"],
    ["ladle", "Royal Jelly Ladle", "Muôi Sữa Ong Chúa", "T3-B", "T2-B + 3 Magma Beef", "Đồng đội gục được hồi sinh khi bạn trọn chuỗi"],
    ["sushi", "Apprentice Yanagiba", "Dao Sushi Học Việc", "T1", "hạ boss vùng 2", "—"],
    ["sushi", "Moonlight Yanagiba", "Dao Ánh Trăng", "T2-A", "20 Swordfish Fillet + 1 Golden", "Chí mạng lan sang con bên cạnh"],
    ["sushi", "Eclipse Blade", "Nguyệt Thực", "T3-A", "T2-A + 3 Abyss Tentacle", "Chém đúng nhịp +1 bước Chuỗi Nấu (tối đa +3)"],
    ["sushi", "Abyss Fillet Knife", "Dao Lọc Vực", "T2-B", "20 Weeping Onion + 1 Golden", "Bày Đĩa kết liễu quái dưới 20% máu"],
    ["sushi", "Master Chef's Blade", "Kiếm Bếp Trưởng", "T3-B", "T2-B + 3 Magma Beef", "Mỗi con bị kết liễu cho thêm khẩu phần x3"],
    ["shaker", "Tin Shaker", "Bình Lắc Thiếc", "T1", "hạ boss vùng 3", "—"],
    ["shaker", "Flaming Shaker", "Bình Lắc Lửa", "T2-A", "20 Dragon Chili + 1 Golden", "Chai nổ thành vũng lửa"],
    ["shaker", "Inferno Bar", "Quầy Bar Hoả Ngục", "T3-A", "T2-A + 3 Magma Beef", "Mỗi chai trúng tạo thêm 2 chai nhỏ"],
    ["shaker", "Frost Shaker", "Bình Lắc Băng", "T2-B", "20 Frost Cream + 1 Golden", "Chai làm đóng băng"],
    ["shaker", "Cocktail Tower", "Tháp Cocktail", "T3-B", "T2-B + 3 Abyss Tentacle", "Ném 3 chai cùng lúc theo hình quạt"],
  ];
  const wIcon = Object.fromEntries(weapons.map((w) => [w[0], w[3]]));
  for (const [base, name, vi, tier, forge, effect] of gear) {
    const id = name.toLowerCase().replace(/[^a-z]+/g, "_").replace(/^_|_$/g, "");
    add({ id, cat: "gear", name, vi, icon: wIcon[base], status: "design", tier, desc: effect === "—" ? "Vũ khí gốc của họ " + base + "." : effect,
      tags: ["rèn", base, tier], stats: { "Họ": base, "Bậc": tier, "Rèn bằng": forge }, links: [base] });
  }

  const cats = {
    weapon: { label: "Dụng cụ", icon: "🔪" },
    technique: { label: "Kỹ thuật", icon: "🥢" },
    state: { label: "Trạng thái", icon: "🏷" },
    flash: { label: "Món Chớp Nhoáng", icon: "⚡" },
    ingredient: { label: "Nguyên liệu", icon: "🥕" },
    tree: { label: "Cây nguyên liệu", icon: "🌳" },
    dish: { label: "Món ăn", icon: "🍲" },
    gear: { label: "Vũ khí rèn", icon: "⚒" },
    enemy: { label: "Quái", icon: "👾" },
    area: { label: "Khu", icon: "🗺" },
    building: { label: "Nhà làng", icon: "🏠" },
  };
  return { items, cats, sprites: S };
})();
