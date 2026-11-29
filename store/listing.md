# Blobfall: Rover Blaster: Google Play listing draft (v1)

| | |
|---|---|
| Package | `com.ngstudio.blobfall` |
| Version covered | v1: fully offline, no account, no ads, no in-app purchases, no analytics, only the `VIBRATE` permission |
| Drafted | 22 November 2026 |
| Default language | English (United States) |

> **Placeholders to fill in before submitting:** `[Developer Name]`, `[support@example.com]`, `[Country]`, `[https://example.com]` and `[https://example.com/blobfall/privacy.html]`. Use the same values in `app/src/main/assets/legal/terms.html` and `privacy.html`.

---

## 1. App name

**Blobfall: Rover Blaster** (23 / 30 characters)

Backups, if the name is taken or you want a variant:

| Name | Characters |
|---|---|
| Blobfall: Jelly Rover Blaster | 29 / 30 |
| Blobfall | 8 / 30 |

Keep the title clean: no emoji, no ALL CAPS, no "free", "new", "best", "#1", "offline" or "no ads" in the title.

---

## 2. Short description (max 80)

**Recommended:**

```text
Drag to move, hold to blast! Pop bouncing jelly Gloobs across 10,000 levels.
```

76 / 80 characters.

Alternatives:

| Short description | Characters |
|---|---|
| Blast bouncing jelly blobs that split in two. 10,000 offline arcade levels! | 75 / 80 |
| Pop splitting jelly Gloobs with Zippy's cannon rover. 10,000 levels, offline. | 77 / 80 |

---

## 3. Full description (max 4000)

2,025 / 4,000 characters (counted with line breaks; 1,985 without). Paste everything inside the block:

```text
Zippy the little robot has a big cannon, and the sky is raining Gloobs!

Gloobs are wobbly, cheeky jelly creatures that bounce across eight colorful planets. Blast a big Gloob and it splits into two smaller ones. Blast those and they split again, until every last blob goes splat. Clear the screen, grab your coins and roll on to the next level.

HOW TO PLAY
• Drag anywhere to drive Zippy's rover left and right
• Hold your finger down to blast: the cannon fires while you hold
• Pop big Gloobs into small Gloobs, then pop the small ones too
• Dodge the bouncing blobs and keep your rover in one piece
• Double-tap to dash out of danger, fill the Fever meter for rainbow firepower
• Charge a Super: Mega Beam, Freeze Nova or Meteor Call
• Clear every Gloob to win the level

10,000 LEVELS TO BLAST THROUGH
• A long road of 10,000 levels, from easy warm-ups to wild jelly storms
• A giant boss Gloob waits at every 10th level
• Travel across 8 planets, each with its own look and mood
• Earn stars, beat your best and push one level further

GEAR UP YOUR ROVER
• Spend coins on upgrades for a stronger, faster cannon
• Unlock 30 cannons, each with its own style of fire: lightning, flames, boomerangs, rainbow beams and more
• Collect 30 vehicles, from a taxi and an ice cream van to a mech walker and a UFO, each with its own perk
• Add side weapons and cute pets to ride along with Zippy
• Earn planet themes and menu color themes to change how your game looks
• Everything is earned with in-game coins by playing

MORE WAYS TO PLAY
• Daily missions, a 7-day gift track, a free chest and a Coin Factory
• Daily Challenge with a new twist every day
• Endless mode: how long can you survive the storm?
• Boss Rush: take on the bosses back to back

PLAY ANYWHERE
• Works fully offline, no internet needed
• No account and no sign-in
• No ads and no in-app purchases
• Your progress is saved on your device
• Short levels that fit a coffee break, or a long blasting session

Ready, Zippy? The Gloobs are falling. Time to blast!
```

Notes:
- Every claim matches v1. If ads or purchases ship later, delete "No ads and no in-app purchases" **in the same release** (Play will also show its own "Contains ads" / "In-app purchases" labels).
- Words players search for already appear naturally: cannon, blast, jelly, rover, bouncing, split, levels, boss, planets, upgrades, offline, endless. Google Play has no keyword field, so don't add a keyword list.

---

## 4. Category

**Recommended: Games → Arcade.**

Why: Blobfall's loop is a classic arcade formula: simple one-finger controls, quick skill-based levels, score and star chasing, and steadily rising speed and density. Arcade sets the right expectation for that quick-session, easy-to-learn play and the cute cartoon tone. Action is crowded with mid-core shooters and combat games, where players expect heavier fighting and a cute jelly blaster gets lost.

Fallback: Games → Action, if you later add deeper combat systems. You can change the category at any time in Play Console.

---

## 5. Tags

In Play Console (**Store presence → Store settings → Tags**), choose up to 5 tags. Pick the closest matches that are offered, in this order of priority:

1. Shooter / Shoot 'em up / Arcade shooter (whichever exists)
2. Casual
3. Offline
4. Single player
5. Cartoon / Stylized (or Space)

---

## 6. Contact details

| Field | Value |
|---|---|
| Developer name | `[Developer Name]` (must not contain "Ball Blast", "Voodoo" or any other game or company name) |
| Email (required, shown publicly) | `[support@example.com]` |
| Website (optional) | `[https://example.com]` |
| Phone (optional) | leave blank |
| Privacy policy URL (required) | `[https://example.com/blobfall/privacy.html]` |

Hosting the privacy policy: upload `app/src/main/assets/legal/privacy.html` (and ideally `terms.html`) with the `fonts/` folder next to them, for example on GitHub Pages or Google Sites. The page has no external dependencies. Without the font it falls back to system fonts and still works. The hosted copy and the in-app copy must always say the same thing.

---

## 7. Content rating questionnaire (IARC) guidance

Choose the **Game** category, then answer truthfully. Suggested answers for v1:

| Topic | Answer | Why |
|---|---|---|
| Violence | **Yes, cartoon / fantasy violence only** | The player fires a cannon at cute, non-human jelly creatures (Gloobs) that split and splat into colorful goo. Bosses are giant Gloobs. It is not realistic and involves no humans or real animals. When Zippy is hit, the robot just loses a heart. |
| Blood and gore | **No** | Splats are bright, candy-colored jelly, not blood. No gore or dismemberment. |
| Fear / horror | **No** | Bosses are cartoony and their attacks are clearly warned. |
| Sexual content or nudity | **No** | |
| Bad language | **No** | |
| Drugs, alcohol, tobacco | **No** | |
| Crude humor | **No** | |
| Gambling (real or simulated) | **No** | No casino games, spin wheels or betting. Chests have fixed contents shown before opening, and nothing can be bought with real money. |
| Random items bought with real money (loot boxes) | **No** | No purchases at all in v1. |
| Users can interact or communicate | **No** | No chat, multiplayer, user-generated content or social features. |
| Shares the user's location | **No** | No location access. |
| Digital purchases | **No** | No in-app purchases in v1. |
| Unrestricted internet access / web browser | **No** | No internet permission. Links on the legal pages open in the user's own browser app. |

Expect a low, all-ages rating (for example ESRB Everyone, possibly with a mild fantasy violence descriptor, and PEGI 3 or 7). Accept whatever rating IARC returns. Never adjust answers to get a lower rating. **Retake the questionnaire** before releasing any version that adds ads, purchases, online features or new kinds of content.

---

## 8. Data safety form (v1)

| Question | Answer |
|---|---|
| Does your app collect or share any of the required user data types? | **No** |
| Is all of the user data collected by your app encrypted in transit? | Not asked once you answer "No" (nothing is collected) |
| Do you provide a way for users to request that their data is deleted? | Not asked once you answer "No". In-app, players can still use **Settings → Reset progress** or uninstall. |

The store listing should then show **"No data shared with third parties"** and **"No data collected"**.

Why "No" is accurate for v1:
- The app has **no `INTERNET` permission**, so it cannot transmit anything. The only permission is `VIBRATE`.
- No ads, analytics, crash reporting, account or cloud-save SDKs.
- Progress and settings live only in the app's private storage on the device.
- Android's own Auto Backup and device-to-device transfer (enabled in the manifest backup rules) is a system feature the user controls. Google runs it, and the developer never receives or can access the data. *Assumption:* this is not "collection" by the app. Check the current Data safety help page in Play Console when you fill in the form.

**When ads arrive** (for example AdMob rewarded ads), this changes. The ad SDK typically collects and shares device or other IDs, app interactions and diagnostics for advertising. Before that release, update the Data safety form, the privacy policy (in-app and hosted), the Ads declaration and the content rating, and add a consent dialog (for example Google's UMP).

---

## 9. Other "App content" declarations (v1)

| Declaration | Answer |
|---|---|
| Privacy policy | Hosted URL from section 6 |
| Ads | **No, my app does not contain ads.** The placeholder "ad" screen exists only in debug builds, which are never uploaded. |
| App access | All functionality is available without special access (no login) |
| Advertising ID | **No**, the app does not use the advertising ID. Check that the merged release manifest has no `com.google.android.gms.permission.AD_ID`. |
| Target audience and content | See section 10 |
| News app | No |
| Government app | No |
| Financial features | None |
| Health features | None |

---

## 10. Target audience recommendation

**Select ages 13–15, 16–17 and 18+ only (13+). Don't select any under-13 age group.**

Reasoning:
- Selecting any group under 13 puts the app under Google Play's **Families policy**. That brings extra requirements: only Families self-certified ad SDKs, strict limits on identifiers and data from children, COPPA and similar laws, and stricter review of the listing and ads. v1 would meet these easily because it collects nothing and has no ads. But the planned future rewarded ads would be much more restricted, and changing the age bands later triggers a new review.
- The **content rating** (section 7) and the **target audience** are different things. The game can be rated for everyone while being designed for teens and adults.
- The in-app Terms of Use and Privacy Policy already say the game is **not directed to children under 13**, so the console answers must match.
- The bright cartoon art means Play Console may ask whether the listing could **unintentionally appeal to children**. Answer honestly. Keep the listing aimed at a general or teen audience: no "kids", "for children", "toddler" or "preschool" wording, and no child-targeted imagery. If Google decides the app does appeal to children, Families requirements apply anyway. v1's no-data, no-ads design already meets them.
- If you later want to include under-13s, plan it with Families-compliant ad settings (or no ads) before changing the selection.

---

## 11. Do not use

- **Never use "Ball Blast"**, a registered trademark of Voodoo, in any form ("BallBlast", "Ball-Blast", "Ball Blaster", "Ball Blast 2" and so on). This applies to the title, short and full description, release notes, developer name, icon, feature graphic, screenshots, promo video and any tags or keyword-like text. (The local project folder is called `BallBlast`. That name must never reach the package, app label or listing. The package is `com.ngstudio.blobfall`.)
- **No other game or company names**, including Voodoo or any competitor title, and no "like X", "X-style", "inspired by X", "clone" or "alternative to X".
- **No ranking or performance claims**: "best", "#1", "top", "number one", "hit", "award-winning", "Editors' Choice", download counts or "millions of players". No unattributed testimonials or made-up reviews.
- **No promotional words in the title or icon**: "free", "new", "sale", "no ads", "offline", "download now", "update now". No emoji, ALL-CAPS words, repeated punctuation or decorative symbols (★, ✓) in the title.
- **No keyword stuffing**: no lists of search terms and no repeated words to game search.
- **Screenshots and video must be real gameplay from the release build.** Show no debug overlays or FPS counters, no debug placeholder "ad" screen or "watch ad" dialog, no mock-ups, and no features that are not in v1 (multiplayer, leaderboards, cloud save, events). Don't use other games' art, UI or fonts. Don't use Google Play badges or award graphics inside screenshots.
- **No claims that stop being true**: remove "No ads and no in-app purchases" the moment a version with ads or purchases ships.
- **No child-directed wording** ("kids game", "for children"), to match the 13+ target audience.

---

## 12. Screenshot caption ideas (8)

Short captions (about 30 characters or less) read well at phone size. Use the game's Lilita One font, white text with a magenta or cyan glow, and keep captions out of the bottom 15% so Play's UI doesn't cover them.

| # | Caption | Chars | Suggested real-gameplay shot |
|---|---|---|---|
| 1 | Drag to move. Hold to blast! | 28 | Zippy mid-level, cannon firing, a big Gloob splitting |
| 2 | Pop big Gloobs into tiny ones | 29 | A screen full of mid and small Gloobs right after a split |
| 3 | 10,000 levels across 8 planets | 30 | Level map / route view on a colorful planet |
| 4 | A giant boss every 10th level | 29 | Boss intro card or a boss fight in progress |
| 5 | Upgrade your cannon and rover | 29 | Upgrade screen with coin costs and a powered-up cannon |
| 6 | Collect cannons, rovers and pets | 32 | Garage with a rover on display and a pet equipped |
| 7 | Daily missions, Endless, Boss Rush | 34 | Modes screen or daily missions panel |
| 8 | Blast anywhere, fully offline | 29 | A calm, bright planet scene with Zippy and a Gloob |

Capture these on a real device from a **release** build (portrait, 1080×1920 or higher). Change caption 8 if online features are ever added.
