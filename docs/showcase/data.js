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
    ["spear", "Grill Spear", "Xiên Nướng", "🍢", "ingame", "Đâm xuyên hàng, xâu tối đa 8 con. Phím phụ ném cả xâu đi.", ["skewer", "flambe"], "skewered", ["soaked", "sliced"], { "Chuỗi Nấu đầu": "4 bước", "Vai trò": "gom quái, đánh xa" }, "Cây Lò Rèn: nhánh Cleaver (1 điểm, x2 nếu đã có Dao Sushi)"],
    ["ladle", "Hotpot Ladle", "Muôi Lẩu", "🥄", "ingame", "Múc vũng nước dùng trên đất (tối đa 3). Đứng trong vũng: chạy nhanh x1.3, hồi máu.", ["simmer", "season"], "soaked", ["sliced", "tenderized"], { "Chuỗi Nấu đầu": "4 bước", "Vai trò": "khống chế, hỗ trợ" }, "Cây Lò Rèn: nhánh Pan (1 điểm, x2 nếu đã có Đèn Khò)"],
    ["sushi", "Sushi Blade", "Dao Sushi", "🍣", "ingame", "Chém theo nhịp 0.5 giây: bấm đúng nhịp = PERFECT x2.2 sát thương. Phím phụ Lướt Thái.", ["slice", "plate"], "marked", ["tenderized", "skewered"], { "Chuỗi Nấu đầu": "5 bước", "Vai trò": "diệt boss, kết liễu" }, "Cây Lò Rèn: nhánh Cleaver (1 điểm, x2 nếu đã có Xiên Nướng)"],
  ];
  // Trường phái (chọn ở Cây Lò Rèn, 1 điểm; khi cầm = +1 nguồn vị trên Bánh Xe Vị)
  const STYLES_VI = {
    cleaver: "Butcher 💥 (+20% nổ, +30% sát thương nổ) / Julienne ⚡ (+1 mục tiêu sét, +15% tầm chém)",
    pan: "Iron Wall 🍄 (+12% chí mạng, +10% sát thương) / Wok Hei 🌶 (+8 đốt/giây)",
    shaker: "Salt Storm 🍋 (làm chậm 25%) / Sugar Rush 🍯 (hồi 1 tim mỗi 60 kill, +10% tốc chạy)",
    spear: "Kebab 🍄 (+15% chí mạng, +5% sát thương) / Torch Skewer 🌶 (+6 đốt, vệt lửa khi lướt)",
    sushi: "Omakase 🍄 (+20% sát thương) / Flash Cut ⚡ (+1 mục tiêu sét, +40% sát thương sét)",
    blowtorch: "Crème Brûlée 🍯 (chậm 20%, hồi tim mỗi 70 kill) / Inferno 💥 (+15% nổ, +5 đốt)",
    ladle: "Bone Broth 🍯 (hồi tim mỗi 50 kill) / Acid Stock 🍋 (chậm 30%, +5% sát thương)",
    pepper_mill: "Ghost Pepper 🌶 (+10 đốt) / Lemon Pepper 🍋 (chậm 20%, +10% tầm)",
    whisk: "Meringue 🍯 (hồi tim mỗi 60 kill, +15% tầm) / Charged Whip ⚡ (+2 mục tiêu sét)",
    rolling_pin: "Bowling 💥 (+20% nổ, +40% sát thương nổ) / Dough Wall 🍄 (+10% chí mạng, +15% sát thương)",
  };
  // Cơ chế riêng ★ của mỗi trường phái (cùng vị = cùng cơ chế)
  const SIG_VI = {
    "💥": "★ chí mạng → nổ thêm phía trước", "⚡": "★ giết quái → sét nhảy sang 1 con gần",
    "🌶": "★ giết quái → lửa lan sang quái quanh", "🍋": "★ giết quái → bắn nước muối làm chậm cả đám",
    "🍯": "★ mỗi lần hồi máu → sóng đường hất văng", "🍄": "★ bước nấu liên tiếp cộng dồn +6% sát thương (tối đa +30%)",
  };
  for (const k in STYLES_VI) STYLES_VI[k] = STYLES_VI[k].split(" / ").map(p => { const e = Object.keys(SIG_VI).find(x => p.includes(x)); return e ? `${p} ${SIG_VI[e]}` : p; }).join(" / ");
  for (const [id, name, vi, icon, status, desc, natives, leaves, triggers, stats, unlock] of weapons) {
    add({ id, cat: "weapon", name, vi, icon, status, desc, tags: ["vũ khí", ...natives], stats: Object.assign({ "Mở khoá": unlock, "Trường phái": STYLES_VI[id] }, stats),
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
    desc: "Lính chạy nhanh, đi thành bầy hàng trăm con. Chui từ đất lên. 1/3 số anh đào là loại tự nổ: áp sát, phình to 1 giây (vòng đỏ trên đất) rồi nổ, mất 1 tim nếu đứng trong vòng, quái đứng cạnh cũng ăn 30 sát thương. Giết nó lúc đang phình là huỷ nổ.", tags: ["quái", "bầy", "aoe"], stats: { "Máu": 30, "Tốc độ": 2.5, "Tự nổ": "r 1.9, gồng 1s" }, links: ["blast_cherry"] });
  add({ id: "enemy_lightning_corn", cat: "enemy", name: "Lightning Corn", vi: "Bắp Sấm Sét", icon: "🌽", img: S + "icon_lightning_corn.png", status: "ingame",
    desc: "Lính bắn xa: giữ khoảng cách 4.5–6.5 m, lùi khi bị áp sát, đi vòng quanh người chơi. Cứ 3.5–5.5 giây gồng 0.9 giây (vạch đỏ dài 8 m) rồi phóng sét thẳng. Đứng ra khỏi vạch là né được.", tags: ["quái", "bầy", "đánh xa"], stats: { "Máu": 40, "Tốc độ": 1.8, "Sét": "8 m, gồng 0.9s" }, links: ["lightning_corn"] });
  add({ id: "enemy_fire_chili", cat: "enemy", name: "Fire Chili", vi: "Ớt Phun Lửa", icon: "🌶️", status: "ingame",
    desc: "Lính áp sát nhanh. Khi cách 3 m thì phồng má 0.75 giây (hình nón đỏ dưới đất) rồi phun lửa hình nón dài 3.3 m trước mặt. Tinh anh: vòng lửa hình khuyên bán kính 1.3–3.6 m, ôm sát nó hoặc chạy xa là an toàn.", tags: ["quái", "bầy", "aoe"], stats: { "Máu": 36, "Tốc độ": 2.2, "Tỉ lệ": "14%" }, links: ["elite"] });
  add({ id: "enemy_spore_shroom", cat: "enemy", name: "Spore Shroom", vi: "Nấm Bào Tử", icon: "🍄", status: "ingame",
    desc: "Chậm, trâu, đứng xa 5.5–7.5 m. Nén mũ 1.2 giây rồi ném đám bào tử vào đúng chỗ người chơi (vòng đỏ báo trước). Bào tử đọng thành vũng độc xanh 3.2 giây, đứng trong đó cứ 0.9 giây mất 1 tim. Tinh anh ném 3 vũng thành hàng ngang.", tags: ["quái", "bầy", "đánh xa", "vùng độc"], stats: { "Máu": 55, "Tốc độ": 1.3, "Tỉ lệ": "11%" }, links: ["elite"] });
  add({ id: "elite", cat: "enemy", name: "Elite", vi: "Quái Tinh Anh", icon: "💀", status: "ingame",
    desc: "Quái to x1.7, viền vàng, máu trâu. Xuất hiện ở Tổ Tinh Anh. Có kỹ năng AoE riêng: Bắp tinh anh bắn quạt 3 tia sét, Anh Đào tinh anh dậm đất vòng tròn bán kính 3 m (gồng 1.1 giây), Ớt tinh anh phun vòng lửa, Nấm tinh anh ném 3 vũng độc. Tối đa 5 quái gồng cùng lúc, cách nhau ≥0.22 giây để cảnh báo không đè kín màn hình.", tags: ["quái", "tinh anh"], stats: { "Kích thước": "x1.7" }, links: ["elite_nest"] });
  add({ id: "boss_molten_cherry", cat: "enemy", name: "Molten Blast Cherry", vi: "Anh Đào Dung Nham", icon: "👑", status: "ingame",
    desc: "Boss vùng 1, 3 phase theo máu. Phase 1 (100%): Dậm Đất, Mưa Bom, Lao Ngòi, Quạt Pháo Hoa. Phase 2 (66%, Fuse Lit): thêm Vòng Lửa Hội, ra chiêu nhanh hơn 15%, sân nổi giận. Phase 3 (33%, Grand Finale): thêm Pháo Hoa Xoắn Ốc, nhanh hơn 30%. Mỗi lần đổi phase boss bất tử ~2 giây, nói một câu, rung màn hình. Thanh Thế đầy thì boss gục 4 giây: đứng choáng, không ra chiêu, nhận +50% sát thương; lần sau Thế cần nhiều hơn 45%.", tags: ["quái", "boss", "phase", "gục"],
    stats: { "Kích thước": "x3.2", "Máu": "x55", "Phase": "100% / 66% / 33%", "Thế": "100, +45% mỗi lần gục", "Gục": "4 s, +50% sát thương", "Gọi lính": "9 / 8 / 7 s" }, links: ["boss", "boss_poise"] });
  add({ id: "boss_poise", cat: "skill", name: "Poise & Stagger", vi: "Thế & Gục", icon: "💫", status: "ingame",
    desc: "Thanh vàng dưới thanh máu boss. Mỗi đòn trúng làm đầy Thế; chí mạng x1.6, nhát thứ 3 x1.4, bước Chuỗi Nấu x1.2, Đập Chảo x1.8, bước Plate x2.5, Món Hoàn Thành x3. Ngừng đánh 1,5 giây thì Thế tụt dần. Đầy = STAGGERED!: boss gục 4 giây, đòn đang báo trước bị huỷ. Thanh máu boss có vệt trễ (phần mất đứng 0,4 giây rồi rút) và vạch mốc phase; quái tinh anh có thanh máu trên đầu; tim người chơi nháy và vỡ khi mất.",
    tags: ["boss", "cảm giác đánh"], stats: { "Thế đầu": 100, "Tụt": "14/s", "Gục": "4 s", "Sát thương khi gục": "+50%" }, links: ["boss_molten_cherry"] });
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
    ["forge", "Tool Forge", "Lò Rèn", "⚒", "Mỗi cấp +1 điểm rèn. [F] mở Cây Dụng Cụ: 3 gốc → 6 nhánh → Cán Bột ghép, nhánh anh em giá x2", "50 / 110 / 180"],
    ["pantry_house", "Pantry", "Kho Lương", "🥫", "Cảm Hứng đầy nhanh hơn 12% mỗi cấp (ra món sớm hơn)", "35 / 80 / 140"],
    ["market", "Spice Market", "Chợ Gia Vị", "🌶", "+20% xu sau mỗi chuyến mỗi cấp", "45 / 100 / 170"],
  ];
  for (const [id, name, vi, icon, desc, cost] of buildings) {
    add({ id, cat: "building", name, vi, icon, status: "ingame", desc, region: "village", tags: ["làng", "xây nhà"],
      stats: { "Giá cấp 1/2/3": cost + " xu", "ID trong code": id === "pantry_house" ? "pantry" : id }, links: id === "forge" ? ["spear", "sushi", "blowtorch", "ladle", "pepper_mill", "whisk", "rolling_pin"] : [] });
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

  // ── Đồ rèn = trường phái: chọn trường phái = rèn đồ T2, tinh thông = đồ T3 (mạnh cơ chế ★) ──
  const gear = [
    ["cleaver", "Ember Cleaver", "Butcher", "T2", "Chọn trường phái Butcher (1 điểm Lò Rèn)", "★ Chí mạng nổ thêm phía trước"],
    ["cleaver", "Volcano Cleaver", "Butcher ★★", "T3", "Tinh thông Ember Cleaver (2 điểm Lò Rèn)", "Nổ to hơn (+40% tầm, x1.8 sát thương)"],
    ["cleaver", "Thunder Cleaver", "Julienne", "T2", "Chọn trường phái Julienne (1 điểm Lò Rèn)", "★ Giết quái → sét nhảy 1 con"],
    ["cleaver", "Stormbutcher", "Julienne ★★", "T3", "Tinh thông Thunder Cleaver (2 điểm Lò Rèn)", "Mỗi con chết phóng sét sang 2 con, tối đa 6 con mỗi đòn"],
    ["pan", "Cast-Iron Wok", "Iron Wall", "T2", "Chọn trường phái Iron Wall (1 điểm Lò Rèn)", "★ Bước nấu liên tiếp +6% (tối đa +30%)"],
    ["pan", "Gravity Wok", "Iron Wall ★★", "T3", "Tinh thông Cast-Iron Wok (2 điểm Lò Rèn)", "Combo cộng dồn tới +48%"],
    ["pan", "Firework Wok", "Wok Hei", "T2", "Chọn trường phái Wok Hei (1 điểm Lò Rèn)", "★ Giết quái → lửa lan"],
    ["pan", "Supernova Wok", "Wok Hei ★★", "T3", "Tinh thông Firework Wok (2 điểm Lò Rèn)", "Lửa lan từ tối đa 4 xác, rộng hơn, đốt +50%"],
    ["shaker", "Frost Shaker", "Salt Storm", "T2", "Chọn trường phái Salt Storm (1 điểm Lò Rèn)", "★ Giết quái → nước muối làm chậm"],
    ["shaker", "Cocktail Tower", "Salt Storm ★★", "T3", "Tinh thông Frost Shaker (2 điểm Lò Rèn)", "Nước muối từ tối đa 4 xác, rộng hơn, chậm 70%"],
    ["shaker", "Candy Shaker", "Sugar Rush", "T2", "Chọn trường phái Sugar Rush (1 điểm Lò Rèn)", "★ Mỗi lần hồi máu → sóng đường"],
    ["shaker", "Cotton Candy Tower", "Sugar Rush ★★", "T3", "Tinh thông Candy Shaker (2 điểm Lò Rèn)", "Sóng đường cực lớn (tầm 5, +75% sát thương)"],
    ["spear", "Harpoon Skewer", "Kebab", "T2", "Chọn trường phái Kebab (1 điểm Lò Rèn)", "★ Bước nấu liên tiếp +6% (tối đa +30%)"],
    ["spear", "Leviathan Harpoon", "Kebab ★★", "T3", "Tinh thông Harpoon Skewer (2 điểm Lò Rèn)", "Combo cộng dồn tới +48%"],
    ["spear", "Dragon Spit", "Torch Skewer", "T2", "Chọn trường phái Torch Skewer (1 điểm Lò Rèn)", "★ Giết quái → lửa lan"],
    ["spear", "Phoenix Spit", "Torch Skewer ★★", "T3", "Tinh thông Dragon Spit (2 điểm Lò Rèn)", "Lửa lan từ tối đa 4 xác, rộng hơn, đốt +50%"],
    ["sushi", "Abyss Fillet Knife", "Omakase", "T2", "Chọn trường phái Omakase (1 điểm Lò Rèn)", "★ Bước nấu liên tiếp +6% (tối đa +30%)"],
    ["sushi", "Master Chef's Blade", "Omakase ★★", "T3", "Tinh thông Abyss Fillet Knife (2 điểm Lò Rèn)", "Combo cộng dồn tới +48%"],
    ["sushi", "Moonlight Yanagiba", "Flash Cut", "T2", "Chọn trường phái Flash Cut (1 điểm Lò Rèn)", "★ Giết quái → sét nhảy 1 con"],
    ["sushi", "Eclipse Blade", "Flash Cut ★★", "T3", "Tinh thông Moonlight Yanagiba (2 điểm Lò Rèn)", "Mỗi con chết phóng sét sang 2 con, tối đa 6 con mỗi đòn"],
    ["blowtorch", "Caramel Torch", "Crème Brûlée", "T2", "Chọn trường phái Crème Brûlée (1 điểm Lò Rèn)", "★ Mỗi lần hồi máu → sóng đường"],
    ["blowtorch", "Brûlée Master", "Crème Brûlée ★★", "T3", "Tinh thông Caramel Torch (2 điểm Lò Rèn)", "Sóng đường cực lớn (tầm 5, +75% sát thương)"],
    ["blowtorch", "Napalm Torch", "Inferno", "T2", "Chọn trường phái Inferno (1 điểm Lò Rèn)", "★ Chí mạng nổ thêm phía trước"],
    ["blowtorch", "Sunfire Torch", "Inferno ★★", "T3", "Tinh thông Napalm Torch (2 điểm Lò Rèn)", "Nổ to hơn (+40% tầm, x1.8 sát thương)"],
    ["ladle", "Honey Ladle", "Bone Broth", "T2", "Chọn trường phái Bone Broth (1 điểm Lò Rèn)", "★ Mỗi lần hồi máu → sóng đường"],
    ["ladle", "Royal Jelly Ladle", "Bone Broth ★★", "T3", "Tinh thông Honey Ladle (2 điểm Lò Rèn)", "Sóng đường cực lớn (tầm 5, +75% sát thương)"],
    ["ladle", "Dreamshroom Ladle", "Acid Stock", "T2", "Chọn trường phái Acid Stock (1 điểm Lò Rèn)", "★ Giết quái → nước muối làm chậm"],
    ["ladle", "Dream Cauldron", "Acid Stock ★★", "T3", "Tinh thông Dreamshroom Ladle (2 điểm Lò Rèn)", "Nước muối từ tối đa 4 xác, rộng hơn, chậm 70%"],
    ["pepper_mill", "Reaper Mill", "Ghost Pepper", "T2", "Chọn trường phái Ghost Pepper (1 điểm Lò Rèn)", "★ Giết quái → lửa lan"],
    ["pepper_mill", "Carolina Grinder", "Ghost Pepper ★★", "T3", "Tinh thông Reaper Mill (2 điểm Lò Rèn)", "Lửa lan từ tối đa 4 xác, rộng hơn, đốt +50%"],
    ["pepper_mill", "Citrus Mill", "Lemon Pepper", "T2", "Chọn trường phái Lemon Pepper (1 điểm Lò Rèn)", "★ Giết quái → nước muối làm chậm"],
    ["pepper_mill", "Zest Cyclone", "Lemon Pepper ★★", "T3", "Tinh thông Citrus Mill (2 điểm Lò Rèn)", "Nước muối từ tối đa 4 xác, rộng hơn, chậm 70%"],
    ["whisk", "Cloud Whisk", "Meringue", "T2", "Chọn trường phái Meringue (1 điểm Lò Rèn)", "★ Mỗi lần hồi máu → sóng đường"],
    ["whisk", "Pavlova Whisk", "Meringue ★★", "T3", "Tinh thông Cloud Whisk (2 điểm Lò Rèn)", "Sóng đường cực lớn (tầm 5, +75% sát thương)"],
    ["whisk", "Volt Whisk", "Charged Whip", "T2", "Chọn trường phái Charged Whip (1 điểm Lò Rèn)", "★ Giết quái → sét nhảy 1 con"],
    ["whisk", "Tesla Whisk", "Charged Whip ★★", "T3", "Tinh thông Volt Whisk (2 điểm Lò Rèn)", "Mỗi con chết phóng sét sang 2 con, tối đa 6 con mỗi đòn"],
    ["rolling_pin", "Strike Pin", "Bowling", "T2", "Chọn trường phái Bowling (1 điểm Lò Rèn)", "★ Chí mạng nổ thêm phía trước"],
    ["rolling_pin", "Perfect Game Pin", "Bowling ★★", "T3", "Tinh thông Strike Pin (2 điểm Lò Rèn)", "Nổ to hơn (+40% tầm, x1.8 sát thương)"],
    ["rolling_pin", "Marble Pin", "Dough Wall", "T2", "Chọn trường phái Dough Wall (1 điểm Lò Rèn)", "★ Bước nấu liên tiếp +6% (tối đa +30%)"],
    ["rolling_pin", "Fortress Pin", "Dough Wall ★★", "T3", "Tinh thông Marble Pin (2 điểm Lò Rèn)", "Combo cộng dồn tới +48%"],
  ];
  const wIcon = Object.fromEntries(weapons.map((w) => [w[0], w[3]]));
  for (const [base, name, vi, tier, forge, effect] of gear) {
    const id = name.toLowerCase().replace(/[^a-z]+/g, "_").replace(/^_|_$/g, "");
    add({ id, cat: "gear", name, vi, icon: wIcon[base] || "⚒", status: "ingame", tier, desc: effect === "—" ? "Vũ khí gốc của họ " + base + "." : effect,
      tags: ["rèn", base, tier], stats: { "Họ": base, "Bậc": tier, "Rèn bằng": forge }, links: [base] });
  }

  // ── 4 họ vũ khí mới (đã có trong game) ────────────────────────────────
  const weapons2 = [
    ["rolling_pin", "Rolling Pin", "Cán Bột", "🥖", "Giữ chuột: cục bột lăn trước mặt, to dần và hút quái xung quanh vào. Thả ra: cục bột đập bẹp cả vùng (Cán Dẹt). Phím phụ: ném cán bột lăn dọc đất như bowling.", ["chop", "toss"], "flattened", ["skewered", "whipped"], "Cây Lò Rèn: nhánh Whisk của Sweet Bakery (1 điểm)"],
    ["whisk", "Whisk", "Phới Lồng", "🥚", "Giữ chuột quay phới: càng lâu càng lên nấc (3 nấc), hút quái vào quanh mình; nấc 3 nhấc quái lên không. Thả ra: vòng kem văng (Đánh Bông). Phím phụ: thả lốc kem đứng yên 4 giây làm bẫy.", ["toss", "season"], "whipped", ["soaked", "peppered"], "Cây Lò Rèn: nhánh Shaker (1 điểm, x2 nếu đã có Cối Xay Tiêu)"],
    ["blowtorch", "Blowtorch", "Đèn Khò", "🔥", "Giữ chuột phun tia lửa thẳng, nhiệt tăng dần. Thả lúc thanh nhiệt xanh (55–90) = Khò Bùng mạnh gấp đôi. Đầy 100 thì quá nhiệt, tắt 1,5 giây. Phím phụ: quét lửa nửa vòng.", ["sear", "flambe"], "caramelized", ["marinated", "flattened"], "Cây Lò Rèn: nhánh Pan (1 điểm, x2 nếu đã có Muôi Lẩu)"],
    ["pepper_mill", "Pepper Mill", "Cối Xay Tiêu", "🌶", "Giữ chuột quay cối: bắn hạt tiêu nhanh dần từ 3 lên 12 hạt/giây, mỗi hạt trúng con đầu tiên trên đường bay. Cứ 8 hạt = 1 bước Chuỗi Nấu. Phím phụ: úp cối xả mây tiêu (+3 tầng).", ["season", "slice"], "peppered", ["marked", "caramelized"], "Cây Lò Rèn: nhánh Shaker (1 điểm, x2 nếu đã có Phới Lồng)"],
  ];
  for (const [id, name, vi, icon, desc, natives, leaves, triggers, unlock] of weapons2) {
    add({ id, cat: "weapon", name, vi, icon, status: "ingame", desc, tags: ["vũ khí", "mới", "giữ chuột", ...natives],
      stats: { "Mở khoá": unlock, "Trường phái": STYLES_VI[id], "Để lại": leaves, "Kích nổ": triggers.join(", ") }, links: [...natives, leaves, ...triggers] });
  }
  const states2 = [
    ["flattened", "Flattened", "Cán Dẹt", "🥞", "rolling_pin", "Quái dẹt lép như bánh, bị đánh thì trượt đi như đĩa khúc côn cầu, va vào quái khác."],
    ["whipped", "Whipped", "Đánh Bông", "☁", "whisk", "Quái bọc bọt kem lơ lửng trên không 2 giây: không đi, không cắn được."],
    ["caramelized", "Caramelized", "Cháy Cạnh", "🍮", "blowtorch", "Lớp đường cháy giòn 6 giây; đòn nặng (từ 20 sát thương) làm vỏ vỡ tung, mảnh kẹo bắn trúng quái xung quanh."],
    ["peppered", "Peppered", "Rắc Tiêu", "🧂", "pepper_mill", "Mỗi hạt +1 tầng, đủ 5 tầng thì quái hắt xì: khựng lại, văng quái xung quanh."],
  ];
  for (const [id, name, vi, icon, by, desc] of states2) {
    add({ id, cat: "state", name, vi, icon, status: "ingame", desc, tags: ["trạng thái", "mới"], stats: { "Do ai để lại": by }, links: [by] });
  }
  const flash2 = [
    ["fallen_souffle", "Fallen Soufflé", "Soufflé Sập", "🎂", "whipped", "rolling_pin", "Đập quái đang lơ lửng rơi bịch xuống đất: sóng chấn quanh nó, quái gần đó choáng."],
    ["pressed_kebab", "Pressed Kebab", "Xiên Ép Dẹt", "🥏", "skewered", "rolling_pin", "Cán lên cả xâu que: mọi con trên xâu chịu đòn nặng và bị Cán Dẹt."],
    ["pepper_cyclone", "Pepper Cyclone", "Bão Tiêu", "🌪", "peppered", "whisk", "Phới khuấy trúng quái nhiều tiêu: lốc tiêu hút cả vùng vào, rắc thêm 2 tầng tiêu cho mọi con."],
    ["bisque_foam", "Bisque Foam", "Bọt Súp Kem", "🫧", "soaked", "whisk", "Nước dùng nở thành bọt: cả đám bay lơ lửng 3 giây, để lại vũng nước dùng."],
    ["firecracker_crepe", "Firecracker Crêpe", "Bánh Crêpe Pháo", "🧨", "flattened", "blowtorch", "Quái dẹt bị khò giòn rồi nổ lép bép 3 lần liên tiếp như dây pháo."],
    ["blue_flame_brulee", "Blue Flame Brûlée", "Lửa Xanh Brûlée", "🔵", "marinated", "blowtorch", "Rượu bắt lửa xanh: nổ cháy mạnh quanh quái, mọi con trúng thành Cháy Cạnh."],
    ["peppered_brittle", "Peppered Brittle", "Kẹo Tiêu Vỡ", "💎", "caramelized", "pepper_mill", "Hạt tiêu bắn vỡ lớp đường, mảnh kẹo tẩm tiêu văng ra, rắc 2 tầng tiêu lên quái xung quanh."],
    ["seeking_pepper", "Seeking Pepper", "Tiêu Nhắm", "🎯", "marked", "pepper_mill", "Hạt tiêu trúng quái Đánh Dấu: mọi con bị đánh dấu trong 9 m trúng một loạt tiêu."],
    ["pancake_flip", "Pancake Flip", "Lật Bánh Kếp", "🥞", "flattened", "pan", "Chảo hất quái dẹt lật tung lên trời: sát thương lớn, rơi xuống thì choáng."],
    ["cotton_candy_skewer", "Cotton Candy Skewer", "Xiên Kẹo Bông", "🍭", "whipped", "spear", "Xiên trúng quái đang lơ lửng: xâu được cả chùm, tối đa 12 con."],
    ["sneeze_slice", "Sneeze Slice", "Hắt Xì Lọc Thịt", "🤧", "peppered", "sushi", "Thái quái đang hắt xì hoặc có từ 3 tầng tiêu: sát thương gấp 2,2."],
    ["brulee_crack", "Brûlée Crack", "Đập Vỏ Kẹo", "🔨", "caramelized", "cleaver", "Chặt vỡ vỏ đường: mảnh đường sắc bắn ra, sát thương lớn và làm chậm cả vùng."],
  ];
  const owner2 = Object.fromEntries([...states, ...states2].map((x) => [x[0], x[4]]));
  for (const [id, name, vi, icon, st, trig, desc] of flash2) {
    add({ id, cat: "flash", name, vi, icon, status: "ingame", desc, tags: ["combo", "mới", owner2[st], trig],
      stats: { "Trạng thái": st, "Để lại bởi": owner2[st], "Kích nổ bằng": trig }, links: [st, owner2[st], trig] });
  }

  // ── Phối hợp nhiều người (Bàn Tiệc) ───────────────────────────
  const coop = [
    ["layered_dish", "Layered Dish", "Món Ba Tầng", "🍰", "Quái mang 2 trạng thái của 2 người, người thứ ba kích nổ: nổ cả hai Món Chớp Nhoáng, tầm x1.5."],
    ["plated", "Plated & Clear", "Đã Bày Đĩa · Dọn Món", "🍽", "Quái sống sót sau Món Chớp Nhoáng có vòng đĩa trắng 3 giây. Đồng đội khác đánh trúng: kết liễu miễn phí, hồi 1 tim cho người nấu."],
    ["rush_hour", "Rush Hour", "Giờ Cao Điểm", "⏱", "Thanh Bàn Tiệc đủ 5 nấc: 8 giây mọi đòn để lại cả trạng thái dụng cụ phụ, Món Chớp Nhoáng không tốn thời gian hồi."],
    ["toss_catch", "Toss & Catch", "Tung Hứng", "🤹", "Đòn Đôi: một người hất cả bầy lên trời, người kia bắt trên không, cả bầy nhận trạng thái của người bắt."],
    ["bottle_pass", "Bottle Pass", "Chuyền Chai", "🍾", "Đòn Đôi: ném chai cho đồng đội đập vỡ vào bầy, chai mang thêm trạng thái của người đập."],
    ["shared_pot", "Shared Pot", "Nồi Lẩu Chung", "🍲", "Đòn Đôi: hai vũng nước dùng nhập làm một, sôi thành nồi lẩu khổng lồ 6 giây."],
    ["long_board", "Long Board", "Bàn Thái Dài", "🔪", "Đòn Đôi: cán bột cán phẳng một dải dài, người kia lướt thái dọc dải, chí mạng cả hàng."],
  ];
  for (const [id, name, vi, icon, desc] of coop) {
    add({ id, cat: "coop", name, vi, icon, status: "design", desc, tags: ["co-op", "bàn tiệc"] });
  }

  // ── Nguyên liệu nguy hiểm vùng 2–3 ───────────────────────────
  const ings2 = [
    ["bubble_urchin", "Bubble Urchin", "Nhím Biển Bong Bóng", "coral_abyss", "Umami", 3, "Phồng lên khi bị chạm, nổ gai ra 8 hướng."],
    ["acid_lime", "Acid Lime", "Chanh Axit", "coral_abyss", "Chua", 3, "Vắt nhầm thì axit ăn mòn giáp, tẩm vào dao thì phá giáp quái."],
    ["lantern_squid", "Lantern Squid", "Mực Đèn Lồng", "coral_abyss", "Umami", 2, "Phun mực đen che màn hình; mực phát sáng dẫn đường dưới đáy vực."],
    ["abyss_tentacle", "Abyss Tentacle", "Xúc Tu Vực Thẳm", "coral_abyss", "Umami", 5, "Bị chém đứt vẫn quẫy, quấn chân người nhặt."],
    ["gale_wheat", "Gale Wheat", "Lúa Mì Gió Lốc", "stormgrass", "Ngọt", 2, "Gặt xong bông lúa bay theo gió, phải đuổi theo."],
    ["static_mint", "Static Mint", "Bạc Hà Tĩnh Điện", "stormgrass", "Điện", 3, "Lá dính vào người tích điện, chạm đồng đội là giật."],
    ["thunderbird_egg", "Thunderbird Egg", "Trứng Chim Sấm", "stormgrass", "Điện", 4, "Chim mẹ đuổi theo, gọi sét xuống chỗ người cầm trứng."],
    ["storm_bison_loin", "Storm Bison Loin", "Thăn Bò Bão", "stormgrass", "Cay", 5, "Bò lao thẳng tạo lốc xoáy, phải bắt sống bằng 3 dây."],
  ];
  for (const [id, name, vi, region, flavor, danger, desc] of ings2) {
    add({ id, cat: "ingredient", name, vi, icon: "⚠", status: "design", region, desc, tags: ["nguyên liệu", "nguy hiểm", flavor],
      stats: { "Vị": flavor, "Độ bất ổn": "★".repeat(danger) + "☆".repeat(5 - danger), "Vùng": region === "coral_abyss" ? "Vực Sâu San Hô" : "Đồng Cỏ Giông Bão" } });
  }
  // thói xấu khi mang trong giỏ (Hàng Nguy Hiểm)
  const bagHazard = {
    blast_cherry: "Ngoài đất: ngòi cháy 3 giây rồi nổ. Trong giỏ: bị đánh trúng thì 15% một quả nổ quanh người.",
    lightning_corn: "Ngoài đất: phóng điện vào quái gần nhất mỗi giây, 8 giây thì xì hết. Trong giỏ: chạy nhiều thì tích điện, giật cả đồng đội đứng sát.",
    dragon_chili: "Mang ≥ 3 quả: Cay Xé, chạy nhanh +15% nhưng mất ½ tim mỗi 20 giây.",
    lullaby_shroom: "Lăn né liên tục 3 lần thì ngáp, khựng 0,5 giây.",
    weeping_onion: "Chạy nhanh thì khóc to, kéo quái cả khu.",
    ironshell_egg: "Sau 90 giây nở: ấp kịp ở lửa trại ra thú cưng, không thì ra quái tinh anh.",
    stinger_honey: "Thu hút đàn ong bám theo, đánh cả bạn lẫn quái.",
    magma_beef: "Phải nấu trong 2 khu, quá hạn thành Cháy Khét.",
  };
  for (const it of items) if (bagHazard[it.id]) { it.stats["Hàng nguy hiểm"] = bagHazard[it.id]; it.tags.push("nguy hiểm"); }
  for (const it of items) if (it.id === "blast_cherry" || it.id === "lightning_corn") it.stats["Trong bản thử"] = "đã có: nằm dưới đất là nổ / phóng điện";

  // ── Chiêu boss (cảnh báo trên đất) ───────────────────────────
  const skills = [
    ["boss_slam", "Ground Slam", "Dậm Đất", "⭕", "Vòng tròn", "Vòng lớn dưới chân boss, phần tô lan từ viền vào tâm. Chạy ra ngoài vòng."],
    ["boss_barrage", "Cherry Barrage", "Mưa Bom Anh Đào", "💣", "Nhiều vòng nhỏ", "5–7 vòng nhỏ rơi vào chỗ người chơi đang đứng, nổ lần lượt. Đổi chỗ liên tục."],
    ["boss_dash", "Fuse Dash", "Lao Ngòi Nổ", "➖", "Đường thẳng", "Đường thẳng từ boss tới người chơi, boss lao theo, để lại vệt cháy. Lăn né sang ngang."],
    ["boss_fan", "Firework Fan", "Quạt Pháo Hoa", "🔺", "Hình quạt", "Hình quạt phía trước boss. Vòng ra sau lưng boss."],
    ["boss_ring", "Festival Ring", "Vòng Lửa Hội", "🍩", "Vòng khuyên", "Từ phase 2: chỉ tâm là an toàn. Chạy vào sát boss."],
    ["boss_spiral", "Spiral Finale", "Pháo Hoa Xoắn Ốc", "🌀", "Vòng xoắn", "Phase 3: 14 quả bom anh đào rơi theo vòng xoắn từ boss lan ra ngoài, nổ nối tiếp. Chạy ngược chiều xoắn."],
    ["boss_fuse_pits", "Fuse Pits", "Hạt Pháo Ngòi", "🧨", "Hạt + dây ngòi", "Cơ chế riêng: boss nhả 3–4 hạt pháo, dây ngòi nối về boss, đốm lửa chạy về phía boss. Còn ngòi cháy boss chỉ nhận 15% sát thương. Chém vỡ hết hạt: boss 'bị bỏ hạt', đứng yên 5 giây, nhận x2 sát thương. Để lửa chạy tới: Đại Pháo Hoa nổ vòng lớn + boss hồi 8% máu."],
    ["boss_twin_burners", "Molten Shell · Twin Burners", "Vỏ Dung Nham · Đôi Bếp", "🔥", "Hai bếp đối xứng", "Cơ chế đồng đội: ở mốc 66% và 33% máu boss đóng vỏ, không nhận sát thương, ngừng ra chiêu. Hai bếp hiện đối xứng qua tâm sân, cách xa nhau, một người không đứng cả hai được: phải có người đứng cùng lúc ở cả hai bếp 2.2 giây (rời bếp thì tụt). Nứt vỏ: boss choáng, nhận x2.2 sát thương 5 giây. Hết 15 giây chưa nứt: vỏ phun trào vòng lớn + boss hồi 6% máu. Chơi một mình: một bếp, giữ 3.5 giây. Chờ ngòi pháo xong mới đóng vỏ, không chồng hai cơ chế."],
  ];
  for (const [id, name, vi, icon, shape, desc] of skills) {
    add({ id, cat: "skill", name, vi, icon, status: "ingame", desc, tags: ["boss", "cảnh báo", shape], stats: { "Hình cảnh báo": shape, "Boss": "Molten Blast Cherry" }, links: ["boss_molten_cherry"] });
  }
  add({ id: "boss_arena", cat: "area", name: "Burnt Festival Grounds", vi: "Bãi Pháo Tàn", icon: "🎪", status: "ingame",
    desc: "Bản đồ boss riêng: sạp hội cháy dở viền quanh, vết nứt dung nham thở theo nhịp, trời đỏ cam, tàn lửa bay. Từ phase 2 (66% máu) sân nổi giận.",
    tags: ["khu", "boss"], stats: { "Khu": "Boss Clearing" }, links: ["boss", "boss_molten_cherry"] });

  // ── Cốt truyện ───────────────────────────────────────────────
  const story = [
    ["lil", "Lil", "Lil (người chơi)", "🧑‍🍳", "Phụ bếp nhỏ nhất làng, chỉ còn con dao phay và nửa trang công thức sư phụ để lại."],
    ["old_salt", "Old Salt", "Ông Mặn", "🧂", "Sư phụ của Lil, bếp trưởng huyền thoại, mất tích khi đuổi theo Kẻ Nuốt Vị."],
    ["granny_pot", "Granny Pot", "Bà Nồi", "🍲", "Trưởng làng, giữ Bếp Chính. Mỗi trang sổ mang về, bà nấu thử và kể một mẩu chuyện cũ."],
    ["sizzle", "Sizzle", "Bác Xèo", "⚒", "Thợ rèn, rèn dụng cụ từ nguyên liệu nguy hiểm."],
    ["peppercat", "Peppercat", "Mèo Tiêu", "🐈", "Mèo buôn gia vị ở Chợ Gia Vị và Chợ Đen, không ai biết nó lấy hàng ở đâu."],
    ["tastebane", "The Tastebane", "Kẻ Nuốt Vị", "🕳", "Cơn đói không đáy đã xé Sổ Thực Đơn Gốc và nuốt vị của thế giới. Trận cuối phải nấu Đại Tiệc cho nó ăn no."],
    ["origin_cookbook", "Origin Cookbook", "Sổ Thực Đơn Gốc", "📖", "Mỗi trang là công thức thuần một vùng. Mất trang thì nguyên liệu nổi điên, đất đai nhạt màu."],
  ];
  for (const [id, name, vi, icon, desc] of story) {
    add({ id, cat: "story", name, vi, icon, status: "design", region: "world", desc, tags: ["cốt truyện"] });
  }
  const regions = [
    ["region_1", "Firework Grove", "Rừng Pháo Hoa", "🎆", "Lễ Hội Pháo Hoa", "Anh Đào Dung Nham", "pháo hoa nổ lại trên trời làng, mở Cán Bột"],
    ["region_2", "Coral Abyss", "Vực Sâu San Hô", "🐚", "Súp Đáy Biển", "Mực Vực Thẳm", "thuỷ triều rút, mở Phới Lồng"],
    ["region_3", "Stormgrass Plains", "Đồng Cỏ Giông Bão", "⛈", "Bánh Mì Sấm", "Bò Bão", "gió đổi chiều, mở Cối Xay Tiêu"],
    ["region_4", "Forge Mountain", "Núi Lò Rèn", "🌋", "Thịt Nướng Núi Lửa", "Bò Dung Nham Gầm Thét", "rèn được vũ khí T3, mở Đèn Khò"],
    ["region_5", "White Tundra", "Lãnh Nguyên Trắng", "❄", "Kem Băng Vĩnh Cửu", "Gấu Kem", "tìm thấy nhật ký Ông Mặn"],
    ["region_6", "Floating Isles", "Quần Đảo Lơ Lửng", "☁", "Trà Mây", "Cá Voi Mây", "lên được Bàn Tiệc Cuối"],
  ];
  const elites = {
    region_1: "Fuse Matriarch, Thunder Corn Captain", region_2: "Swordfish Duelist, Weeping Onion Siren",
    region_3: "Static Marshmallow, Capacitor Hen", region_4: "Ember Skewer Knight, Cinder Chili Brute",
    region_5: "Glacier Flan Sentinel, Rime Pickle Witch", region_6: "Cloudpuff Queen, Honey Stinger Ace",
  };
  for (const [id, name, vi, icon, page, boss, reward] of regions) {
    add({ id, cat: "story", name, vi, icon, status: id === "region_1" ? "ingame" : "design", region: "world", desc: "Vùng đất bị mất trang “" + page + "”. Lấy lại: " + reward + ". Mỗi vùng giữ 3 trang công thức: 1 ở boss, 2 ở elite.",
      tags: ["cốt truyện", "vùng đất"], stats: { "Trang bị nuốt": page, "Boss": boss, "Elite": elites[id], "Khi lấy lại": reward } });
  }
  add({ id: "final_banquet", cat: "story", name: "The Final Banquet", vi: "Bàn Tiệc Cuối", icon: "🍽", status: "design", region: "world",
    desc: "Kẻ Háu Ăn Rỗng (Hollow Gourmand) nuốt Đại Thực Đơn Ngàn Vị; các trang văng khắp 6 vùng và hoá quái nguyên liệu. Gom đủ trang để mở bàn tiệc cuối, giành lại trang Thousand-Flavor Feast.",
    tags: ["cốt truyện", "boss"], stats: { "Boss": "Hollow Gourmand", "Tổng": "13 boss (6 giữ cổng + 7 chúa) · 12 elite · 19 công thức" } });

  // Sổ Menu: mỗi người một cuốn theo vai trò, hạng tăng theo số trang tìm lại
  // 13 boss: mỗi vùng 1 boss giữ cổng + 1 boss chúa, cộng Kẻ Háu Ăn Rỗng. Cơ chế nào cũng cần đồng đội.
  const bossRoster = [
    ["Firework Grove", "Rocket Gourd", "Chuyền Ngòi: ngòi cháy dính vào một người, chạm đồng đội để chuyền, chuyền ngược vào quả bầu để làm nó choáng.", "Molten Blast Cherry", "Hạt Pháo Ngòi + Vỏ Dung Nham / Đôi Bếp (đang có trong game)."],
    ["Coral Abyss", "Brine Urchin Bloom", "Chụm Lại: trước loạt gai lớn, ai đứng chụm với nhau thì chia sát thương; đứng một mình chịu hết.", "Abyssal Squid", "Xúc Tu Ghim: xúc tu ghim một người tại chỗ, đồng đội chém đứt để cứu, cứu xong boss choáng (bản thử: --boss=squid)."],
    ["Stormgrass Plains", "Thunder Hive", "Tản Ra: sét nhảy giữa những người đứng gần nhau, phải giữ khoảng cách.", "Storm Bull", "Đấu Bò: bò khoá một người rồi húc; người đó dụ bò đâm vào cột, đồng đội gõ chuông."],
    ["Forge Mountain", "Bellows Golem", "Ống Bễ: hai ống bễ phải được hai người khác nhau đánh luân phiên để làm nguội lõi.", "Roaring Magma Bull", "Chia Nhiệt: ai cũng nóng dần, đứng cạnh đồng đội để chia bớt trước khi có người sôi trào."],
    ["White Tundra", "Frost Flan Colossus", "Vòng Rã Đông: người bị đóng băng rã nhanh hơn khi có nhiều đồng đội đứng quanh.", "Ice Cream Bear", "Chồng Kem: viên kem chồng lên người làm chậm, chạm đồng đội hoặc bát để dỡ bớt."],
    ["Floating Isles", "Meringue Wyrm", "Neo Lại: gió quét sân, ai đứng gần đồng đội thì không bị thổi bay.", "Cloud Whale", "Đảo Tách: sân tách làm hai đảo, phải gõ chuông ở cả hai đảo cùng lúc để phá vỏ."],
    ["The Final Banquet", "", "", "Hollow Gourmand", "Phục Vụ Món: boss gọi món, cả đội thả đúng nguyên liệu quý lên đĩa của nó · Thực Đơn Vọng: lặp lại mọi cơ chế đã gặp."],
  ];
  for (const [region, gate, gm, lord, lm] of bossRoster) {
    const slug = lord.toLowerCase().replace(/[^a-z]+/g, "_");
    if (gate) add({ id: "gate_" + gate.toLowerCase().replace(/[^a-z]+/g, "_"), cat: "enemy", name: gate, vi: "Boss giữ cổng · " + region, icon: "🚪", status: "design", region: "world",
      desc: gm, tags: ["boss", "coop", "boss giữ cổng"], stats: { "Vùng": region, "Cơ chế": gm } });
    if (lord !== "Molten Blast Cherry") add({ id: "lord_" + slug, cat: "enemy", name: lord, vi: "Boss chúa · " + region, icon: "👑", status: lord === "Molten Blast Cherry" || lord === "Abyssal Squid" ? "ingame" : "design", region: "world",
      desc: lm, tags: ["boss", "coop", "boss chúa"], stats: { "Vùng": region, "Cơ chế": lm } });
  }
  add({ id: "prime_ingredients", cat: "story", name: "Prime Ingredients", vi: "Nguyên Liệu Quý", icon: "🍯", status: "ingame", region: "world",
    desc: "Mỗi cuốn menu nấu từ một loại nguyên liệu quý: Marrow Bone (Tank), Ember Pepper (DPS), Golden Honey (Healer), Storm Leaf (Support). Có càng nhiều, menu càng lên cấp (tối đa 5). Elite (35%) và boss (mỗi người 1 viên) rơi ra đất, loại ngẫu nhiên, ai đi qua thì nhặt, nên hay vào tay người không cần. Kéo viên đó từ túi (góc dưới trái) ra ngoài và thả: nó rơi xuống đất chỗ con trỏ, đồng đội đi qua nhặt (người vừa thả không tự nhặt lại trong 2.5 giây).",
    tags: ["menu", "coop", "kéo thả"], stats: { "Tank": "+1 giáp, +1 mỗi 2 cấp", "DPS": "+15% sát thương, +5%/cấp", "Healer": "hồi 1 tim mỗi 45 kill, -4 kill/cấp", "Support": "+10% tốc độ +2%/cấp, quái gần chậm 15% +3%/cấp" }, links: ["menu_book"] });
  add({ id: "menu_book", cat: "story", name: "Menu Book", vi: "Sổ Menu", icon: "📖", status: "ingame", region: "world",
    desc: "Mở bằng [B] hoặc bấm dòng Menu trên HUD: cuốn sách bìa da, lật trang (A/D, góc trang, ruy băng). Trang đầu: hạng menu + chọn nhánh vai trò. 4 trang nhánh: công thức thuộc nhánh, thang hạng, món hiểm. 7 trang vùng: boss, elite, 3 trang công thức thất lạc. Hạng càng cao đĩa quý càng dễ ra và mở thêm món hiểm (mạnh kèm cái giá).",
    tags: ["menu", "HUD", "coop"], stats: { "Hạng": "Street Stall 0 · Bistro 3 · Fine Dining 7 · Royal Banquet 12 · Legend's Feast 17", "May đĩa": "+0 / 15 / 30 / 50 / 80%", "Món hiểm": "0 → 4 (nhánh mình mở trước, bật/tắt trong sổ)" } });
  const roles = [
    ["menu_tank", "Hearty Stewpot", "Nồi Hầm (Tank)", "🍲", "+1 tấm giáp", "ingame", "Iron Cauldron Stew: +3 giáp, -30% tốc độ"],
    ["menu_dps", "Blazing Wok", "Chảo Lửa (DPS)", "🔥", "+15% sát thương", "ingame", "Inferno Chili: +60% sát thương, tự bỏng mỗi 30s"],
    ["menu_healer", "Sweet Bakery", "Lò Bánh Ngọt (Healer)", "🧁", "cả đội hồi 1 tim mỗi 45 kill (có nguồn hồi máu thì nhanh hơn 20%)", "ingame", "Sugar Crash Cake: +2 tim tối đa, -20% tốc độ"],
    ["menu_support", "Tea House", "Trà Quán (Support)", "🍵", "+10% tốc độ · quái quanh bạn chậm 15%", "ingame", "Overbrewed Tea: +25% tốc độ, +10% sát thương, -1 tim tối đa"],
  ];
  // Mỗi nhân vật: khai vị của 2 vị riêng + bộ dụng cụ sở trường riêng (loadout lưu theo nhân vật)
  const charKit = {
    menu_tank: ["Chua + Umami", "Pan (có sẵn) → Ladle"],
    menu_dps: ["Nổ + Cay", "Cleaver (có sẵn) → Spear / Sushi Knife"],
    menu_healer: ["Ngọt + Chua", "Whisk (có sẵn) → Rolling Pin / Blowtorch"],
    menu_support: ["Điện + Nổ", "Shaker (có sẵn) → Pepper Mill"],
  };
  for (const [id, name, vi, icon, perk, status, risky] of roles) {
    add({ id, cat: "story", name, vi, icon, status, region: "world", desc: "Nhân vật / nhánh Sổ Menu. " + perk + ". Chỉ nấu khai vị thuộc 2 vị của mình (món chính, đồ uống, tráng miệng thì ai cũng nấu) và chỉ cầm dụng cụ sở trường. Chọn ở trang đầu Sổ Menu, đổi được giữa các ván.",
      tags: ["menu", "vai trò", "coop"], stats: { "Thưởng": perk, "Khai vị": charKit[id][0], "Dụng cụ": charKit[id][1], "Món hiểm": risky }, links: ["menu_book"] });
  }

  // Ghép Vị (Bánh Xe Vị) + gắn món Khai Vị vào Chuỗi Nấu — thay hệ cộng hưởng 2/4/6 cũ
  add({ id: "flavor_wheel", cat: "flavor", name: "Flavor Wheel", vi: "Bánh Xe Vị", icon: "🎡", img: "flavor_wheel.png", status: "ingame",
    desc: "6 vị xếp vòng: Nổ → Cay → Ngọt → Chua → Umami → Điện → Nổ. Hai vị kề nhau (mỗi vị ≥1 nguồn) ghép thành món fusion; hai vị đối diện (mỗi vị ≥2 nguồn) là fusion Tương Phản, khó gom hơn nhưng mạnh hơn. Độ mạnh = min(nguồn 2 vị). Nguồn vị: món Khai Vị trên khay, trường phái dụng cụ đang cầm, món gắn vào Chuỗi (x2 nếu đứng trước bước Season đã qua Cook).",
    tags: ["ghép vị", "build"], stats: { "Cặp kề": "6", "Cặp Tương Phản": "3 (Nổ/Chua, Cay/Umami, Ngọt/Điện)", "Ở đâu": "HUD góc phải dưới" } });
  add({ id: "garnish_chain", cat: "flavor", name: "Attach Dish to Chain", vi: "Gắn món vào Chuỗi Nấu", icon: "🔗", status: "ingame",
    desc: "Trong bảng sửa chuỗi (Tab), mỗi bước gắn được tối đa 1 món Khai Vị. Món gắn không còn luôn bật mà kích hoạt khi bước đó đánh trúng, mạnh x2. Gắn đúng nhóm kỹ thuật (ái lực) thêm x1.5. Món đứng trước một bước Season (đã qua Cook) đếm 2 nguồn vị. Món chạy theo thời gian (Stinger Honey, Magma Meatball, Honey Glaze, Ember Skewers, Static Popcorn) luôn bật; Stinger Honey gắn vào thì mỗi lần trúng +3 kill vào bộ đếm.",
    tags: ["chuỗi nấu", "build"], stats: { "Ái lực": "Cay/Điện → Cook · Chua/Nổ → Prep · Ngọt → Season · Umami → Plate", "Ô bước": "hiện icon món, ✦ = đúng ái lực" } });
  const fusions = [
    ["firecracker", "Firecracker", "Pháo Tép", "🧨", "Nổ + Cay", "Vụ nổ bắn mảnh cháy: quái dính nổ bị đốt thêm 6+4n/giây."],
    ["caramel_chili", "Caramel Chili", "Ớt Rim Đường", "🍬", "Cay + Ngọt", "Đòn có đốt phủ kẹo lên quái, làm chậm 15+10n% (tối đa 60%)."],
    ["sweet_sour", "Sweet & Sour", "Chua Ngọt", "🥢", "Ngọt + Chua", "Giết quái bằng đòn làm chậm đổ đầy nồi sốt: hồi 1 tim mỗi 34−6n kill như vậy (tối thiểu 12)."],
    ["ceviche", "Ceviche", "Gỏi Chanh", "🐟", "Chua + Umami", "Chí mạng bằng đòn làm chậm gây 250+50n% thay vì 200% (x3 ở n=1)."],
    ["dashi_spark", "Dashi Spark", "Tia Dashi", "🍥", "Umami + Điện", "Tia sét có thể chí mạng (theo tỉ lệ chí mạng của bạn); sét chí mạng nhảy tiếp sang n+1 con."],
    ["popcorn_storm", "Popcorn Storm", "Bão Bắp Rang", "🍿", "Điện + Nổ", "Mỗi vụ nổ phóng n tia sét vào quái gần đó (sét giết quái lại có thể nổ tiếp)."],
    ["pickle_bomb", "Pickle Bomb", "Bom Dưa Muối", "🫙", "Nổ ⇄ Chua (Tương Phản)", "Quái chết vì đòn làm chậm luôn phát nổ, vụ nổ +30+20n% sát thương."],
    ["maillard", "Maillard Crust", "Lớp Vỏ Maillard", "🥩", "Cay ⇄ Umami (Tương Phản)", "Chí mạng áp chảo mặt đất dưới mục tiêu: vụ nổ lửa 20+15n sát thương + đốt nặng."],
    ["sugar_rush", "Sugar Rush", "Cơn Sốt Đường", "🍭", "Ngọt ⇄ Điện (Tương Phản)", "Cứ mỗi 30−4n kill (tối thiểu 14), bão kẹo đánh sét 8 con."],
  ];
  for (const [id, name, vi, icon, pair, desc] of fusions) {
    add({ id: "fusion_" + id, cat: "flavor", name, vi, icon, status: "ingame", desc, tags: ["ghép vị", pair.includes("Tương Phản") ? "tương phản" : "cặp kề"],
      stats: { "Cặp vị": pair, "n": "độ mạnh = min(nguồn 2 vị)" + (pair.includes("Tương Phản") ? " − 1" : "") }, links: ["flavor_wheel"] });
  }
  const dominants = [
    ["boom", "Big Bang", "Nổ", "💥", "+25% tỉ lệ nổ, +80% sát thương nổ", "−1 tim tối đa"],
    ["spicy", "Ghost Pepper", "Cay", "🌶", "+20 đốt/giây, +15% sát thương", "Mỗi 40 giây tự bỏng mất 1 tim (không chết)"],
    ["sweet", "Sugar High", "Ngọt", "🍯", "+2 tim tối đa, hồi máu sớm hơn 20 kill", "Tụt đường: −20% sát thương"],
    ["sour", "Puckered", "Chua", "🍋", "+30% làm chậm, +15% sát thương", "−15% tốc chạy"],
    ["umami", "Kokumi", "Umami", "🍄", "+25% chí mạng", "Đòn không chí mạng −20% sát thương"],
    ["shock", "Overcharged", "Điện", "⚡", "+3 mục tiêu sét, +60% sát thương sét", "Thời gian nối Chuỗi Nấu −25%"],
  ];
  for (const [id, name, fl, icon, good, bad] of dominants) {
    add({ id: "dominant_" + id, cat: "flavor", name, vi: "Át vị " + fl, icon, status: "ingame",
      desc: "Khi vị " + fl + " có ≥3 nguồn và nhiều hơn gấp đôi mọi vị khác. Thưởng: " + good + ". Nhược điểm: " + bad + ".",
      tags: ["ghép vị", "át vị"], stats: { "Thưởng": good, "Nhược điểm": bad }, links: ["flavor_wheel"] });
  }

  add({ id: "seed_garden", cat: "flavor", name: "Seed Garden", vi: "Vườn Hạt Giống", icon: "🌱", status: "ingame",
    desc: "Quái tinh anh (30%, +15% mỗi người thêm) và boss (3 hạt, +2 mỗi người thêm) rơi hạt giống theo vị. Đi chung thưởng chung: chủ phòng tung hạt, cả đội ai cũng nhận đủ; xu dọn phòng +25% mỗi người thêm. Trồng ở Vườn (Bếp, phím G): 6 ô 3x2, mỗi chuyến thám hiểm lớn 1 nấc, 2 nấc là chín. Hai cây kề nhau có vị ghép được trên Bánh Xe Vị có 40% lai thành cây HYBRID: thu 5 + 3 nông sản hai vị và 1 Sao.",
    tags: ["làng", "build", "coop"], stats: { "Ô vườn": "6", "Chín sau": "2 chuyến", "Lai": "40% khi vừa chín" }, links: ["flavor_wheel", "bento"] });
  add({ id: "bento", cat: "flavor", name: "Bento", vi: "Hộp Cơm", icon: "🍱", status: "ingame",
    desc: "Dùng nông sản nấu tối đa 3 món (4 khi Bếp Lv2) mang vào chuyến sau, mở ra ngay đầu trận. Giá 2 nông sản cùng vị món; Đĩa Sứ +2, Bạc +4, Vàng +4 và 1 Sao. Trong trận không còn bảng chọn món: lên cấp Bếp (đầy Cảm Hứng) thì bếp tự nâng một món đang có hoặc tặng món mới hợp vị, không che màn hình.",
    tags: ["làng", "build", "coop"], stats: { "Ô hộp": "3 (+1 Bếp Lv2)", "Đĩa Vàng": "6 nông sản + 1 Sao" }, links: ["seed_garden"] });
  add({ id: "camp_stove", cat: "flavor", name: "Camp Stove", vi: "Bếp Dã Chiến", icon: "🔥", status: "ingame",
    desc: "Quái rơi nguyên liệu theo vị xuống đất (thường 5%, tinh anh 1, boss 3 + 1 Sao). Ai đi qua thì nhặt vào túi (hàng ô trên khung vũ khí); kéo ô ra ngoài để vứt xuống đất cho đồng đội. Phòng sạch quái thì bấm C mở Bếp Dã Chiến: nấu món nhân vật mình nấu được, ăn ngay. Cùng giá Hộp Cơm (2 cùng vị, đĩa xịn tốn thêm, Đĩa Vàng cần Sao). Hết chuyến, nguyên liệu thừa thành nông sản.",
    tags: ["trận", "build", "coop"], stats: { "Phím": "C (phòng sạch)", "Rơi": "5% / tinh anh 1 / boss 3+Sao" }, links: ["bento", "seed_garden"] });
  add({ id: "ranch", cat: "flavor", name: "Ranch", vi: "Chuồng Nuôi", icon: "🐖", status: "ingame",
    desc: "Trong bảng Vườn: mua con vật bằng xu (tối đa 4), chúng đi lang thang cạnh Bếp. Mỗi chuyến thám hiểm mỗi con cho 2 nông sản theo vị, 15% thêm 1 Sao. Gà Lửa (Boom, 40), Heo Sấm Sét (Shock, 60), Cừu Kẹo (Sweet, 60), Bò Nấm (Umami, 80). Hạt giống có phẩm: Fine (+1 nông sản, 50% Sao), Premium (+2, chắc Sao); tinh anh 25% rơi Fine, boss rơi 1 Premium.",
    tags: ["làng", "build"], stats: { "Tối đa": "4 con", "Mỗi chuyến": "2 nông sản/con" }, links: ["seed_garden", "bento"] });

  add({ id: "chef_stats", cat: "flavor", name: "Chef Stats", vi: "Chỉ Số Đầu Bếp", icon: "📊", status: "ingame",
    desc: "Phím I (làng và trong ván): mọi chỉ số đang có chia 3 cột Đầu bếp · Tấn công · Hẹn giờ & rủi ro, kèm tim, dụng cụ, hệ, trường phái, món đang bật và vị trội. Chỉ số 0 hiện mờ, có lợi xanh, bất lợi đỏ. HUD làng: đồng vàng PixelLab lấp lánh + số xu đếm nhảy.",
    tags: ["ui"], stats: { "Phím": "I" }, links: ["ranch"] });

  add({ id: "world_map", cat: "flavor", name: "World Map & Anomalies", vi: "Bản Đồ Thế Giới & Anomaly", icon: "🗺", status: "ingame",
    desc: "Cổng Thám Hiểm mở Bản Đồ Thế Giới: 7 vùng (huy hiệu PixelLab), vùng khoá phủ sương trôi, đường đã mở chảy sáng. Hạ boss vùng nào thì Cột Mốc vùng đó trồi lên và sáng, lần sau dịch chuyển thẳng tới; vùng mới mở cạnh cột mốc thì đi bộ tới. Quái mạnh theo vùng (x1 → x4), không theo số chuyến. Anomaly ẩn: sau khi dọn khu có thể xuất hiện vết nứt tím gần như vô hình, lại gần mới rõ; chạm vào gây Sự Kiện (Surge / Echo), thắng thì mở vùng mới, công thức hoặc hạt giống (màn mở khoá có tia sáng xoay). Bản đồ hiện gợi ý cho từng anomaly còn ẩn.",
    tags: ["thế giới", "khám phá"], stats: { "Vùng": "7", "Anomaly": "13" }, links: ["chef_stats"] });
  add({ id: "cook_pot", cat: "flavor", name: "Cook Pot", vi: "Nồi Nguyên Liệu", icon: "🍲", status: "ingame",
    desc: "Thay Chuỗi Nấu 5 bước: chém thường chỉ là chém. Quái rơi nguyên liệu theo vị, nhặt vào nồi 5 ô ở đáy màn hình. Giữ [F] rồi thả để nấu lúc nào tuỳ ý. Độ chín: thả sớm = Tái (x0.8), thả đúng vùng = Vừa (x1.5), muộn = Chín (x1), giữ quá 1.9s = Cháy (x0.35, hỏng công thức). Sơ chế: nguyên liệu cùng vị với Trường phái đang cầm vào nồi có viền vàng, tính 2 phần. vị trội quyết định kiểu món nổ (Firework Feast, Storm Bowl, Hotpot, Sweet Feast, Thunderbomb Platter...), đầy nồi thì món to gấp nhiều lần. Đúng bộ vị của một công thức trong Menu Book thì ra món hiếm và mở công thức.",
    tags: ["nấu", "chiến đấu"], stats: { "Ô nồi": "5", "Vùng Vừa": "0.95-1.3s", "Sơ chế": "x2 phần" }, links: ["world_map"] });

  add({ id: "infuse", cat: "flavor", name: "Infuse", vi: "Tẩm Vị", icon: "🧂", status: "ingame",
    desc: "Mỗi dụng cụ cận chiến có 1 khe Tẩm (chọn ở Cây Lò Rèn, không thêm nút). Cùng một vị, mỗi kiểu dụng cụ ra hành vi khác: Cherry Powder (dao: nổ mỗi nhát 4, chảo: nổ 3 con trúng, xiên: cắm bom 1s), Chili Oil (đổ vũng dầu), Lemon Brine (vũng nước chanh làm chậm), Static Salt (phóng sét). Tương tác môi trường: lửa, vụ nổ, quái đang cháy chạm dầu/rượu thì bắt lửa và cháy lan; sét đánh vào vũng nước thì giật cả vũng và lan sang vũng nước chạm nhau. Vị mở khi tìm được trang đầu của vùng vị đó.",
    tags: ["build", "dụng cụ", "nguyên tố"], stats: { "Vị tẩm": "4", "Kiểu dụng cụ": "dao / chảo / xiên" }, links: ["region_specialty", "cook_pot"] });

  add({ id: "region_specialty", cat: "flavor", name: "Region Specialties", vi: "Đặc Sản Vùng", icon: "🏅", status: "ingame",
    desc: "Tìm đủ mọi trang công thức của một vùng trong Menu Book thì mở vĩnh viễn 1 kỹ thuật đổi cách Nồi nấu: Cherry Mines (món Vừa rải 3 mìn anh đào), Whirlpool (hút quái vào trước khi nổ), Live Wire (mỗi ô sơ chế phóng 1 tia sét), Charcoal (món Cháy thành vũng lửa, không còn yếu), Flash Freeze (làm chậm 50%), Second Helping (cứ 3 món hồi 1 tim), Thousand Flavors (vùng Vừa rộng thêm 50%).",
    tags: ["nấu", "build", "menu book"], stats: { "Đặc sản": "7", "Điều kiện": "đủ trang vùng" }, links: ["cook_pot"] });

  // Món trong ván (Hộp Cơm + Bếp tự nâng khi lên cấp): mỗi món 1 cơ chế + 1 điều kiện/đánh đổi, 3 cấp Simple/Tasty/Exquisite
  const runDishes = [
    ["blast_cherry", "Blast Cherry Bombs", "Bom Anh Đào", "Khai Vị", "Nổ", "Xác quái nổ; mỗi con đứng gần xác +25/40/60% sát thương và tầm nổ. Xác nằm một mình thì nổ xịt (30%)."],
    ["fuse_salad", "Sticky Fuse Salad", "Gỏi Ngòi Nổ", "Khai Vị", "Nổ", "Gắn ngòi lên 1 con, sau 2 giây nổ 30/50/80, mỗi đòn nó nhận trong lúc chờ +25%. Chết trước thì ngòi rơi, nổ nửa sức."],
    ["magma_meatball", "Magma Beef Meatball", "Thịt Viên Dung Nham", "Khai Vị", "Nổ", "Mỗi 6 giây ném viên thịt vào đám đông nhất (40/65/100). Dưới 3 con đứng gần nhau thì giữ lại, nạp dần tới x3."],
    ["lightning_corn", "Lightning Corn", "Ngô Điện Nướng", "Khai Vị", "Điện", "Mỗi bước nấu phóng tia sét nhảy 1/2/5 lần, mỗi lần −30%. Không còn ai để nhảy (boss một mình) thì sét tiếp đất vào mục tiêu x2.5/x3/x4, cấp Exquisite choáng 0.3 giây."],
    ["capacitor_rolls", "Capacitor Spring Rolls", "Chả Giò Tụ Điện", "Khai Vị", "Điện", "Đòn không giết tích 1 điện (tối đa 10/16/24). Kill kế tiếp xả hết: 5 sát thương mỗi điện, chia cho tối đa 4 con. Hợp đánh quái trâu."],
    ["static_popcorn", "Static Popcorn", "Bắp Rang Tĩnh Điện", "Khai Vị", "Điện", "Di chuyển tích điện (0.5 giây/tầng, tối đa 4/6/9), bước nấu sau phóng 1 tia 12 sát thương mỗi tầng. Đứng yên thì rò mất."],
    ["dragon_chili", "Dragon Chili", "Ớt Rồng", "Khai Vị", "Cay", "Mỗi đòn +1 tầng lửa (3/5/8 đốt/giây mỗi tầng). Đủ 5 tầng thì bùng cháy, lan 2 tầng cho mọi con xung quanh."],
    ["wok_chili", "Wok-Fired Chili", "Ớt Xào Lửa Lớn", "Khai Vị", "Cay", "Đánh con đang cháy sẵn +35/60/100% sát thương; con chưa cháy không được gì."],
    ["ember_skewers", "Ember Skewers", "Xiên Than Hồng", "Khai Vị", "Cay", "Lộn né để lại vụ nổ lửa 10/16/26 + đốt. Còn nửa tim trở xuống thì to và nóng gấp đôi."],
    ["stinger_honey", "Stinger Honey", "Mật Ong Ong Độc", "Khai Vị", "Ngọt", "Hồi 1 tim mỗi 40/30/22 kill. Đầy máu thì thành khiên mật ong đỡ 1 đòn (tối đa 1/1/2 khiên)."],
    ["honey_glaze", "Honey Glaze Wings", "Cánh Gà Phết Mật", "Khai Vị", "Ngọt", "Mỗi lần được hồi máu, sóng mật nổ quanh người: 25/40/65 sát thương + chậm 50%. Không hồi máu thì không có sóng."],
    ["rock_candy", "Rock Candy Crust", "Vỏ Kẹo Đá", "Khai Vị", "Ngọt", "Đầy tim thì đòn +25/40/60% sát thương. Bị đánh trúng thì vỏ nứt 6 giây."],
    ["weeping_onion", "Weeping Onion", "Hành Khóc", "Khai Vị", "Chua", "Đòn làm chậm 30%. Quái bị chậm liên tục từ 3 giây trở lên nhận thêm +30/50/80% sát thương."],
    ["brine_pickles", "Brine Pickles", "Dưa Muối Nước Mặn", "Khai Vị", "Chua", "Đòn làm chậm 15%. Giết con đang bị chậm thì vỡ nước muối, làm chậm 35/50/65% mọi con trong 2.5m. Con không bị chậm chết thì không văng gì."],
    ["tentacle_salad", "Abyss Tentacle Salad", "Gỏi Xúc Tu Vực Thẳm", "Khai Vị", "Chua", "Mỗi bước nấu thứ 3 quất xúc tu: kéo mọi con trong 4m về mục tiêu và làm chậm 30/45/60%."],
    ["lullaby_shroom", "Lullaby Shroom", "Nấm Ru Ngủ", "Khai Vị", "Umami", "Đòn đầu lên con chưa bị ai đánh luôn chí mạng (+20/40/70% sát thương chí mạng). Boss: cứ 10/8/6 giây một lần chí mạng chắc."],
    ["savory_broth", "Savory Broth", "Nước Dùng Đậm Đà", "Khai Vị", "Umami", "Chí mạng +1 tầng Đậm Đà (+6/9/14% sát thương mỗi tầng, tối đa 5). Bước không chí mạng mất 1 tầng."],
    ["swordfish_flakes", "Swordfish Flakes", "Cá Kiếm Bào", "Khai Vị", "Umami", "Con bị đánh còn dưới 10/15/22% máu thì bị kết liễu (boss: một phần ba ngưỡng)."],
    ["whirlwind_noodles", "Whirlwind Noodles", "Mì Lốc Xoáy", "Món chính", "", "Bước nấu rộng thêm 25/45/70%, đổi lại −15% sát thương."],
    ["seared_swordfish", "Seared Swordfish", "Cá Kiếm Áp Chảo", "Món chính", "", "Mỗi bước nấu thứ 3 phóng 3/5/8 dao bay xuyên (60% sát thương). Bước 1 và 2 không có."],
    ["shaking_beef", "Shaking Beef", "Bò Lúc Lắc", "Món chính", "", "Bước chỉ trúng 1–2 con thì +40/70/110% sát thương. Trúng cả đám không được gì."],
    ["tentacle_kebab", "Tentacle Kebab", "Xiên Xúc Tu", "Món chính", "", "Mỗi bước nấu quất con xa nhất trong 5/6/8m (60% sát thương) và kéo nó về. Không có con nào ở xa thì không quất."],
    ["blazing_ginger_tea", "Blazing Ginger Tea", "Trà Gừng Rực Lửa", "Đồ uống", "", "Mỗi 8/6/4 giây một vòng lửa quanh người. Bị 6 con trở lên vây thì vòng to và nóng gấp đôi."],
    ["thunder_smoothie", "Thunder Smoothie", "Sinh Tố Sấm", "Đồ uống", "", "Mỗi 7/5/3 giây sét đánh 6 con. Quanh đó dưới 3 con thì cả 6 tia dồn vào con trâu nhất."],
    ["lullaby_tea", "Lullaby Shroom Tea", "Trà Nấm Ru Ngủ", "Đồ uống", "", "Mỗi 12/10/7 giây ru ngủ mọi con trong 4m trong 2 giây (trừ boss). Đòn đầu lên con đang ngủ +50% rồi nó tỉnh."],
    ["magma_espresso", "Magma Espresso", "Cà Phê Dung Nham", "Đồ uống", "", "Mỗi 10/8/6 giây: 3 bước nấu kế tiếp +60% sát thương, nhưng chạy chậm 25% tới khi dùng hết."],
    ["flan", "Caramel Flan", "Bánh Flan", "Tráng miệng", "", "+1/1/2 tim tối đa, hồi đầy. Mỗi tim thêm −4% tốc chạy."],
    ["chili_jelly", "Chili Jelly", "Thạch Ớt", "Tráng miệng", "", "+25/40/60% sát thương khi còn 3 tim trở xuống."],
    ["breeze_gelato", "Breeze Gelato", "Kem Gió", "Tráng miệng", "", "+8/12/18% tốc chạy, gấp đôi trong 2 giây sau khi lộn né."],
    ["magnet_mochi", "Lucky Mochi", "Mochi May Mắn", "Tráng miệng", "", "+10/15/25% cơ hội ra đĩa quý, gấp đôi khi đã hết lượt đổi."],
    ["magma_pie", "Magma Beef Pie", "Bánh Bò Dung Nham", "Tráng miệng", "", "+1/2/3 tim tối đa và hồi luôn số tim đó. Nhân nặng: −5% sát thương mỗi tim."],
    ["frost_brulee", "Frost Brûlée", "Crème Brûlée Băng", "Tráng miệng", "", "+1/2/3 tấm giáp, mỗi tấm đỡ 1 đòn trước khi mất tim. Tấm vỡ mọc lại sau 8 giây không bị đánh."],
    ["corn_churros", "Lightning Corn Churros", "Churros Ngô Điện", "Tráng miệng", "", "+1/1/2 lượt dash. Đổi lại mỗi lượt hồi chậm hơn 10% mỗi cấp món."],
    ["frost_cream", "Frost Cream", "Kem Băng", "Tráng miệng", "", "Đòn thứ 3 lên cùng một con thì đóng băng nó 1.5 giây. Đánh con đang đóng băng thì vỡ băng: +50% và văng 2/3/5 mảnh băng vào quái gần đó."],
  ];
  for (const [id, name, vi, course, fl, desc] of runDishes) {
    add({ id: "run_" + id, cat: "dish", name, vi, img: "../../assets/icons/px/dish_" + id + ".png", status: "ingame", desc,
      tags: ["món", "trong ván", course].concat(fl ? ["vị " + fl] : []), stats: { "Nhóm": course, "Vị": fl || "không vị", "Cấp": "Simple / Tasty / Exquisite" },
      links: fl ? ["flavor_wheel"] : [] });
  }

  add({ id: "dash_charges", cat: "coop", name: "Dash Charges", vi: "Lượt Dash", icon: "💨", status: "ingame",
    desc: "Nhân vật có 3 lượt lộn né (dash), mỗi lượt hồi trong 1.6 giây. HUD hiện các ô xanh trên thanh Chuỗi Nấu, ô đang hồi đầy dần từ dưới lên. Món Churros Ngô Điện cộng thêm lượt.",
    tags: ["di chuyển", "HUD"], stats: { "Mặc định": "3 lượt", "Hồi": "1.6 giây/lượt" }, links: ["run_corn_churros"] });
  add({ id: "armor", cat: "coop", name: "Armor", vi: "Giáp", icon: "🛡", status: "ingame",
    desc: "Tấm giáp đỡ trọn 1 đòn trước khi mất tim (kèm 0.6 giây bất tử). Tấm vỡ mọc lại từng tấm một sau 8 giây không bị đánh. Có được từ món Crème Brûlée Băng. HUD hiện ô bạc bên trái các ô dash.",
    tags: ["phòng thủ", "HUD"], stats: { "Mọc lại": "8 giây không bị đánh" }, links: ["run_frost_brulee"] });

  const cats = {
    weapon: { label: "Dụng cụ", icon: "🔪" },
    flavor: { label: "Ghép Vị", icon: "🎡" },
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
    coop: { label: "Phối hợp", icon: "🤝" },
    skill: { label: "Chiêu boss", icon: "⚠" },
    story: { label: "Cốt truyện", icon: "📖" },
  };
  return { items, cats, sprites: S };
})();
