# Blobfall gear expansion — 30 cannons, 30 vehicles, a collection Garage (29 Nov 2026)

Follows [`VEHICLES_WEAPONS_PLAN.md`](VEHICLES_WEAPONS_PLAN.md). The owner asked for at least 30 cannons and 30
genuinely different vehicles, a look at what similar games do, and more polish.

## 1. What the market does (summary of the research)

Games studied: Ball Blast (Voodoo), Cannon Shot! (SayGames), Mob Control (Voodoo), Archero and Survivor.io (Habby),
Hill Climb Racing 2, Tank Stars, Brawl Stars. Sources are listed at the end.

| Pattern | Who does it | What we take from it |
|---|---|---|
| Each weapon has **one distinct rule** | Mob Control's 7 cannons (shotgun, rapid, lucky, Big Bertha …); Ball Blast is criticised because its cannons differ only in looks | Every new cannon has its own mechanic (table below) |
| One **rarity colour ladder** players already read | Archero, Survivor.io: grey → green → blue → purple → gold → red | Common · Uncommon · Rare · Epic · Legendary · Mythic, same colours |
| **Progress gate, then coins** | HCR2 (rank + coins), Mob Control (base level) | Every item has an unlock level and a price; top items cost gems |
| **Try before you buy** with a rewarded ad | Unity / CrazyGames ad guidance, Brawl Stars training cave | Garage **TRY**: watch an ad, play one level with the item (not kept) |
| **Collection screen** with "owned X / N" and the next unlock | Brawl Stars | Garage grids show *COLLECTION 10 / 30* and *Next: … · Lv N* |
| Few clear **stats + one perk** per vehicle | HCR2 (engine, tyres, suspension), Tank Stars | Vehicle cards: one perk, three bars (attack, defence, utility) |
| Pitfalls to avoid | Ball Blast (cosmetic-only cannons, ads after every match), Mob Control (best cannon paywalled), Survivor.io (heavy duplicate grind) | No forced ads (only opt-in rewarded), every item buyable with coins except 4 top cannons/vehicles (gems, which are earnable), no duplicates/shards |

## 2. Cannons: 9 → 30

New cannons are data in `game/core/weapons.gd` (one shared engine of mechanics), so adding more later is a table
row plus a model. Balance: with the bot at the expected upgrades (levels 30–70), every cannon wins 41/41 and clears
in 16.5–19.7 s (Blaster 18.1 s), so none is a trap and none makes the others pointless.

| Rarity | Cannons (mechanic) |
|---|---|
| Common | Blaster (straight), Scatter Gun (5-pellet short-range fan), Burst Rifle (3-shot bursts), Twin Spread (fan) |
| Uncommon | Wave Gun (sine-wave bolts), Spiral Blaster (sweeping fire), Gatling Buzz (very fast), Acid Spitter (splash + burn), Pulse Laser (beam) |
| Rare | Star Thrower (wall-bouncing stars), Flame Jet (short-range burning jet), Tesla Coil (chain lightning), Boomerang (pierces out and back), Ricochet Discs, Bubble Mortar (lobbed shells that burst at Gloob height) |
| Epic | Star Sniper (slow, piercing, high crit), Plasma Orb, Swarm Launcher (4 homing micro-missiles), Thunder Cannon (chain on impact), Rocket Pod, Shrapnel Cannon (bursts into 6 shards) |
| Legendary | Rail Gun (instant line through the whole column), Frost Shard (chill), Prism Beam (3 beams), Cryo Storm (piercing chilling fan), Inferno (exploding fireballs + burn) |
| Mythic | Void Launcher (huge implosion), Sun Lance (wide beam), Meteor Gun (meteors from the sky), Rainbow Ray (5 beams) |

New status effect: **burn** (damage over 2 s, smoke on burning Gloobs, works on bosses).

## 3. Vehicles: 10 → 30

Every vehicle is a different real-world archetype, modelled in the art studio (`art/project/rovers.gd`,
`rovers2.gd`), with wheels, skis, walking feet or hover thrusters. Perks come from one table
(`tools/gen_catalog.py`) and feed both the battle and the menus.

| Rarity | Vehicles (perk) |
|---|---|
| Common | Classic Zip, Taxi (+5% coins, +3% fire rate), Tuk-Tuk (dash 2 s), Police Cruiser (+5% crit) |
| Uncommon | Monster Wheels (+1 heart), Ice Cream Van (+15% coins), Hover Tank (dash 1.6 s), School Bus (+2 hearts) |
| Rare | Moon Buggy (+10% fire rate), Ambulance (free revive), Candy Cart (+10% coins), Tractor (+1 heart, +6% dmg), Tread Tank (start shielded), Hot Rod (+12% fire rate) |
| Epic | Steam Crawler (+15% Super), F1 Racer (dash 1.4 s, +6% rate), Bulldozer (shield + heart), Star Shuttle (magnet), Garbage Truck (+20% coins), Blaze Rig (+10% dmg), Cement Mixer (+8% dmg, +1 heart) |
| Legendary | Mars Rover (+25% Super), Jet Bike (dash 1.2 s, +5% crit), Snowmobile (dash 1.5 s, magnet), Pirate Cart (coins + crit), UFO Saucer (huge magnet, Super) |
| Mythic | Mech Walker (heart, crit, dmg), Dragon Wagon (+15% dmg), Lunar Lander (a new shield every 20 s), Pumpkin Coach (revive, coins, Super) |

## 4. Garage

* Cannons, Vehicles and Side Arms are now **3-column rarity grids** with a collection counter and the next unlock.
* Tapping a card opens a **detail sheet**: live preview with the item fitted, rarity + role chips, stat bars,
  BUY / EQUIP / STAR UP and **TRY** (rewarded ad → one level with the item, then back to your own gear).
* Pets and Supers stay as lists (4 and 3 items).

## 5. Engineering notes

* `tools/gen_catalog.py` writes the cannon / vehicle / side-weapon tables of both `game/meta/catalog.gd` and
  `app/.../data/Catalog.kt`; the Kotlin parity tests check the loadouts against Godot.
* Vehicles with mixed wheel sizes (tractor, racer, hot rod) carry `wheel_sizes` in the sprite manifest.
* `game/tools/weapon_balance.gd` compares any list of cannons or side weapons with the bot.

## Sources
Mob Control cannons: touchtapplay.com/best-cannons-to-have-in-mob-control · Ball Blast reviews: App Store id1383187127 ·
Archero rarity and fusion: levelwinner.com/?p=25094 · Survivor.io merge tiers: theclashify.com/survivorio-io-merge-guide ·
HCR2 vehicles: gameskinny.com (HCR2 unlockable vehicles), App Store id1146465836 · Brawl Stars rarities: supercell.com
release notes · rewarded-ad placements: unity.com/blog/8-ad-placements-to-boost-your-hyper-casual-ltv-meta-gameplay,
docs.crazygames.com/resources/rewarded-ads-deep-dive
