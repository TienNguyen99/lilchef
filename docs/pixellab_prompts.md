# PixelLab prompts: Lilchef style lock

Use these settings for every new asset so the whole set looks like the work of one artist.
Approved, in-game style anchors: Abyssal Squid, tentacle, cherry bomb, firework seed, ink puddle, the 4 prime ingredients, and the burner.

## 1. Fixed settings (do not change between batches)

| Setting | Value |
|---|---|
| Tool | `create_1_direction_object` |
| `size` | `32` → 64 candidates per call = **10 generations** (cheapest tier) |
| `view` | `top-down` |
| `style_images` | 4 anchors, base64 PNG: `assets/characters/boss/tentacle.png`, `assets/characters/boss/cherry_bomb.png`, `assets/items/primes/marrow_bone.png`, squid frame 0 (top-left 32×32 cell of `assets/characters/mobs/abyssal_squid.png`) |
| `palette_name` | `Lilchef Ember Abyss` |
| `palette` | see below (taken from the approved sprites, 28 colours) |
| Animation | `animate_object` v3, 4 frames, `keep_first_frame=false` (1 gen per animation) |

```json
["#020201","#040315","#070911","#161d37","#340601","#331d1b","#44241d","#4f3c3b",
 "#6e0a17","#33155d","#193e50","#315761","#743814","#9f141b","#c2171c","#df1a19",
 "#586b74","#e64916","#8b7564","#e06b1a","#af8d6c","#8896aa","#fab52a","#c4b089",
 "#f9d142","#feed5f","#c9cfc6","#e9efe3"]
```

## 2. Shared prefix (`description`, and the start of every `item_descriptions` entry)

```
chunky 32px pixel art game sprite, 3/4 top-down view, bold 1px dark outline,
2-3 tone cel shading, light from top-left, soft dark blue-black shadow side,
readable silhouette at small size, transparent background, no text, no UI frame
```

Monsters/bosses add:
```
plant/ingredient monsters: faceless, NO eyes, NO mouth; read the mood from silhouette, glow and texture.
animal-shaped monsters (bull, bear, whale, serpent...): KEEP their eyes. Never add or remove facial features without asking the user.
Ingredient-inspired body (food, kitchen, sea, weather), not a cute mascot, not a hooded humanoid
```

Prohibited in every prompt: `smile, kawaii, chibi, hood, cloak, straw hat, human`. The cloak and straw hat belong to the chef; monsters must never wear them. Plant/ingredient prompts also add `eyes, face`.

## 3. Batches (each = 1 call with 64 slots)

Fill each list up to 64 entries by repeating every item 3-5 times. That gives several versions of each, and you pick the best.

### Batch A: Bosses (12; the squid is already done, and Molten Blast Cherry is redrawn faceless)
```
Molten Blast Cherry: giant cracked cherry bomb body, molten orange seams, burning stem fuse, no face
Rocket Gourd: tall striped gourd strapped with firework tubes, sparking fuse crown
Brine Urchin Bloom: huge sea urchin flower, salt-crystal spines, teal brine glow at core
Storm Bull: bull-shaped storm cloud of bread dough, lightning horns, crackling hooves
Thunder Hive: hanging hive made of corn cobs, electric bees as yellow sparks
Roaring Magma Bull: bull of cooled black lava rock, glowing magma cracks, ember mane
Bellows Golem: iron kitchen bellows body, coal furnace core, two pump arms
Ice Cream Bear: hulking bear silhouette made of stacked ice cream scoops, waffle-cone claws
Frost Flan Colossus: giant wobbling flan, frozen caramel top, icicle drips
Cloud Whale: puffy cloud whale, meringue belly, tiny bell hanging from fin
Meringue Wyrm: long coiled serpent of piped meringue, toasted tips, wind swirls
Hollow Gourmand: empty dinner cloche floating over a dark void, silver cutlery limbs
```

### Batch B: Elites (12)
```
Fuse Matriarch: round mother bomb carrying smaller bomb eggs
Thunder Corn Captain: armored corn cob with electric husk banner
Swordfish Duelist: swordfish body standing upright, long blade bill, fin cape
Weeping Onion Siren: layered purple onion, peeling layers like a gown, tear drops of brine
Static Marshmallow: fluffy marshmallow cube, static sparks in its fuzz
Capacitor Hen: hen-shaped copper kettle, coil tail, glowing lid
Ember Skewer Knight: stack of skewered meats and peppers as armor, flaming skewer lance
Cinder Chili Brute: huge charred chili pepper with smoking cracks, heavy fists
Glacier Flan Sentinel: flan pillar with frozen caramel shield plate
Rime Pickle Witch: hunched frosty pickle with ice-crystal brine bottle staff
Cloudpuff Queen: cluster of cotton-candy clouds with a sugar-crystal crown
Honey Stinger Ace: honey drop body with amber stinger and glassy wings
```

### Batch C: Faceless redraws of the common horde (the current 4 still have faces and break the style)
```
blast cherry minion: small cherry bomb with short fuse, no face
lightning corn minion: corn cob crackling with static, husk legs, no face
fire chili minion: hopping chili pepper with flame tip, no face
spore shroom minion: squat mushroom puffing spore clouds, no face
```

### Batch D: Boss-mechanic props (replace temporary meshes and labels)
```
bronze bell on wooden post (Split Isles / Matador)
cracked stone pillar with rope marks (Matador)
iron bellows pump lever (Bellows Golem)
empty silver serving plate on pedestal (Course Service)
ice cream bowl, large ceramic (Scoop Stack)
lit fuse rope with spark (Pass the Fuse)
salt-crystal spine shard (Huddle)
frozen ice block holding a shape inside (Thaw Circle)
heat gauge thermometer post (Heat Share)
lightning rod with coil (Spread Out)
```

## 4. Workflow (low on credits)
1. Ask the user before each batch (10 gens per batch). Run one batch, call `get_object` to show the candidate sheet, and let the user pick.
2. `select_object_frames` only for the chosen ones, then `dismiss_review` the rest.
3. Animate only those that move: bosses get walk + windup (2 × 1 gen), elites get walk (1 gen). Props stay static.
4. Pack into the 128×128 sheet the horde already uses: row 0 idle, row 1 walk, row 2 windup, row 3 hurt.
5. VFX (glows, shells, explosions, dissolves) stay shaders. Do not draw them in PixelLab.

Estimate: A + B + C + D = 40 gens to draw, plus about 36 gens to animate (12 bosses × 2 + 12 elites × 1). About 76 of ~1791 remaining.
