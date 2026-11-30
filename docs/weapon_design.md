# Weapon redesign: one verb per tool

Today every melee weapon is the same loop: hit, hit, finisher, and each finisher pushes the 5-step Cooking Chain one step. The numbers differ, the decisions don't.

Goal: each tool asks a **different question** of the player, rooted in a real kitchen action. The Cooking Chain stays, but each tool **feeds** it in its own way instead of "finish the combo = +1 step".

| Tool | Kitchen verb | Core loop | Feeds the Cooking Chain when... |
|---|---|---|---|
| **Cleaver** | Dicing | Each hit on the **same** enemy leaves a dice mark (max 4). The 5th hit on a marked enemy splits it into "diced cubes" that scatter and hit nearby enemies. Rewards focus on one target in a crowd. | ...an enemy is diced |
| **Cast-iron Pan** | Searing + flipping | Hold to **heat** the pan (glows red, 3 levels). Release = smash, the heat level sets damage. At max heat, hit enemies are **flipped** into the air and land on others. Overheat (hold too long) = burns your own hand. | ...a hit lands at max heat |
| **Skewer** | Skewering | Thrusts **pin** enemies onto the skewer (up to 4 carried along, as a moving shield). Press again to **hurl** the whole kebab in a line; damage grows with every enemy on it. | ...a kebab with 3 or more is thrown |
| **Ladle** | Serving + stirring | Sweep = fill the ladle with "broth" from defeated enemies (gauge). Right-click splashes a hot broth puddle (slow + burn) or **serves a teammate** (heal). The co-op support weapon. | ...a full ladle is served or splashed |
| **Sushi Knife** | Precision slicing | Already has a beat. Add: a **3-cut perfect streak** = "omakase", a slow-motion cut that hits every marked enemy on screen. Missing the beat breaks the streak. Pure skill-rhythm weapon. | ...omakase fires |

## Shared rules
- No more "everything is a 3-hit combo". Each tool has its own input: Cleaver taps, Pan holds, Skewer thrust + throw, Ladle sweep + right-click, Sushi on the beat.
- The Cooking Chain needs exactly those weapon "moments" (dice, sear, kebab, serve, omakase). So switching weapons changes how you play, not just the numbers.
- Dishes/buffs in the build can upgrade each verb (e.g. a dish that raises the Cleaver's cube count, or lets the Skewer carry 6).

## Rollout order (least work first, easiest to playtest)
1. Cleaver (dice marks + cube burst): on-hit only, no new input.
2. Skewer (pin + hurl): needs enemy "attached" state.
3. Pan (hold to heat): reuses the hold-input path of the hold tools.
4. Ladle (broth gauge + right-click).
5. Sushi omakase.

PixelLab cost: none required. Effects (marks, cubes, heat glow, broth) are shaders/particles. Optional later: a small sprite for the dice mark and the kebab.
