# Weapon classes (proposal 2026-12-09)

5 weapon types instead of 10. Each one belongs to one Menu (one role) and has its own
tier tree T4 -> T1. Current code is reused: id + attack mechanics kept, the 2 Forge styles
per weapon become the 2 T3 branches, gear = T2, gear3 (mastered) = T1.

| Menu (role) | Weapon type | Base id (mechanics kept) | Core idea |
|---|---|---|---|
| Blazing Wok (DPS, melee) | Blade: Hoanh Dao | cleaver (+ katana beat moves from sushi) | fast close cuts, Slice stacks, rhythm |
| Hearty Stewpot (Tank) | Greatsword | pan | heavy swings, Heat -> Slam, guard + reflect, taunt |
| Hunter's Grill (new, Breaker) | Spear | spear | reveals Prime Cuts on beasts, break them |
| Tea House (Support, ranged debuff) | Throwing Knives (phi dao) | pepper_mill | rapid throws, stack debuffs |
| Sweet Bakery (Healer) | War Fan (iron fan) | ladle | wind sweeps leave healing / haste zones |

Dropped as weapons: shaker, rolling_pin, whisk, blowtorch, sushi (katana folds into Blade T3).
Their best moves can return as T3/T2 signature moves inside the 5 trees.

## Movesets (only LMB, hold LMB, Shift; no new keys)

Each weapon has its own job and its own moves; each T3 branch changes the moves, not just numbers.

| Weapon | Job | LMB | Hold LMB | Shift |
|---|---|---|---|---|
| Hoanh Dao | burst one target, melee | 3-hit cut combo, 3rd = lunge | rhythm cuts speed up to x2, full = Flurry | step-cut dash through enemies |
| Greatsword | hold the line, protect | slow wide cleave, builds Heat | charge overhead, release = Slam (shockwave) | guard: block front, perfect guard reflects + taunts |
| Spear | break Prime Cuts, safe range | long thrust, pierces a line | aim, release = throw (x2 on a cut), returns | vault back + tag cuts around you |
| Throwing Knives | debuff, kite | single knife, fast | fan of 5, speeds up | backflip + drop caltrops (slow) |
| War Fan | heal, control | wind slash (pushes, heals allies hit) | spin = wind well (heal + haste zone) | gust dash: push all enemies away |

T3 branch move changes:

| Weapon | Branch A | Branch B |
|---|---|---|
| Hoanh Dao | Katana: LMB on the 0.5s beat = PERFECT x2.2, Shift = iaido draw slash | Twin Dao: 5-hit dual combo, every hit Bleeds, Shift = spinning cuts |
| Greatsword | Bulwark: guard has no cost, reflect stuns, Slam pulls enemies in | Berserker: no guard, Shift = wild spin, Slam leaves fire |
| Spear | Harpoon: throw pulls the beast / cut toward you | Lancer: thrust charges into a dash-pierce, breaks cuts faster up close |
| Throwing Knives | Serpent: Bleed stacks, Mark explodes | Frost: Chill stacks, 5 = freeze 1.5 s |
| War Fan | Blossom: bigger heals, wells revive a downed ally | Storm: haste + knockback, slash throws a tornado |

T2 adds one signature move per branch, T1 upgrades it (mastery), e.g. Katana T1 Masamune:
every PERFECT leaves a delayed second slash.

## Tier tree (same shape for every weapon)

```
T4  base weapon (starter)
 |-- T3 branch A (style A: flavour + playstyle)      |-- T3 branch B
 |    T2 forged A (stronger + signature move)        |    T2 forged B
 |    T1 legendary A (mastery move)                  |    T1 legendary B
```

Example, Blade: T4 Hoanh Dao -> T3 Katana (beat strikes, PERFECT x2.2) or T3 Twin Dao
(dual cuts, bleed) -> T2 Moonlight Katana / Storm Twin Dao -> T1 Masamune / Thousand Cuts.

## Breaker: Spear "Prime Cuts" (own idea, not a copy)

Role name: Breaker (Blade = Slayer, Greatsword = Guardian, Knives = Hexer, Fan = Mender).

- A beast shows 1-3 glowing Prime Cuts (gold outline at the shoulder, tail, horn...),
  only while you hold the spear or after a thrust tags it.
- Hits on a cut fill its Break bar; ranged throw at a cut counts x2.
- Break: beast staggers, takes +damage for a few seconds, and the cut drops a rare
  ingredient (prime meat, horn spice...) - feeds cooking, not just damage.
- Bosses: each cut broken removes one of their moves (e.g. break the tail = no tail sweep).

## Throwing knives debuffs

Each hit adds 1 stack of the knife's debuff (by T3 branch): Bleed (dot) or Chill (slow);
5 stacks = Mark: marked enemy takes +25% from the whole team.

## Healer War Fan

Sweep = wind arc that heals allies it passes and pushes enemies; ladle zone mechanics become
"wind wells" (stand inside: heal + speed). T3: Blossom Fan (big heals) / Storm Fan (haste + knockback).

## Work order

1. Data: 5 weapons, CHAR_WEAPONS per menu, add Hunter's Grill menu, remap STYLES to T3/T2/T1.
2. Forge tree UI shows T4 -> T1 per weapon.
3. Held sprites: 5 weapons x 4 tiers looks = up to 20 gens; start with 5 base (T4) = 5 gens.
4. Spear Prime Cuts + knife debuff stacks + fan heals (new mechanics).
