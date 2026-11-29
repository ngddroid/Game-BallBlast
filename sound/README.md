# Blobfall audio: `blobsynth.py`

All sound effects and music for *Blobfall: Rover Blaster* are synthesized by one script,
`sound/blobsynth.py`. It uses only the Python 3 standard library and is fully deterministic: it uses fixed
seeds and never reads the clock or `hash()`, so every run produces byte-identical WAVs.

## Regenerate

```sh
python3 sound/blobsynth.py               # everything (about 1.5 min on a 10-core Mac; all cores in parallel)
python3 sound/blobsynth.py coin split    # only the named items
python3 sound/blobsynth.py --list        # all item names
python3 sound/blobsynth.py --analyze     # print duration / peak / RMS / DC / loop-seam stats of existing files
BLOB_DEBUG=1 python3 sound/blobsynth.py music_boss   # also print per-bus levels and limiter activity
```

After rendering, the script prints a stats table for everything it made. Files are written atomically
(`.tmp` + rename) and only to:

| Kind  | Path                                  | Format                                  |
|-------|---------------------------------------|-----------------------------------------|
| SFX   | `game/assets/audio/sfx/<name>.wav`    | 16-bit PCM, mono, 44100 Hz              |
| Music | `game/assets/audio/music/<name>.wav`  | 16-bit PCM, stereo, 32000 Hz, seamless  |

## How it works

* **Oscillators:** sines come from `math.sin`. Saw, square, triangle and 25% pulse come from mip-mapped,
  band-limited additive wavetables with Lanczos smoothing and linear interpolation, so they don't alias. FM
  operator pairs make the bells and the metal sounds.
* **Envelopes:** ADSR, exponential decays, and breakpoint ramps (exponential for pitch and cutoff glides).
* **Filters:** one-pole low-pass/high-pass, RBJ biquads, and a TPT state-variable filter that stays stable
  while it sweeps (whooshes, wah, wobble bass, formant "roar").
* **Space:** a Freeverb-style reverb with 8 damped combs and 4 allpasses. They are block-processed through
  `map()`, so they run at C speed. There's also a quadrature stereo chorus, a ping-pong echo, and
  kick-keyed side-chain pumping.
* **Drums:** synthesized kick (pitch-swept sine and click), snare, 4-burst clap, closed/open hats,
  shaker, crash, toms and a noise riser.
* **Music master:**
  1. The script renders the loop plus a 4 s tail.
  2. It folds the tail onto the start, so reverb and release ring across the loop point.
  3. It removes DC.
  4. It normalizes to RMS -17.6 dBFS.
  5. A circular look-ahead limiter caps peaks at -1.3 dBFS.

  Loop length is exactly `bars * 4 * 60 / BPM` seconds, rounded to the nearest sample.
* **SFX finishing:** a 25 Hz DC/rumble high-pass, short fades at both ends (no clicks), and peak
  normalization per sound. `laser_loop` is exactly periodic over 1 s (every partial and modulator is a
  whole number of Hz), so it gets no fades.

## Music (seamless loops)

| File | Tempo / length | Key | Character |
|------|----------------|-----|-----------|
| `music_menu`     | 100 BPM, 32 bars, 76.8 s  | F major  | Relaxed bouncy synth-pop: kalimba arps, marimba lead, warm pads, soft kick/clap/shaker, round bass |
| `music_battle_a` | 124 BPM, 32 bars, 61.9 s  | G major  | Chip pulse hook, driving octave bass, four-on-the-floor, breakdown and snare build into the loop point |
| `music_battle_b` | 128 BPM, 32 bars, 60.0 s  | Bb major | Swung funky resonant arps, syncopated funk bass, brass stabs, saw lead, bell counter-melody |
| `music_boss`     | 138 BPM, 24 bars, 41.7 s  | D minor  | Big drums, tempo-synced wobble bass, staccato ostinato, square lead, half-time section with tom fill |
| `music_fever`    | 140 BPM, 8 bars, 13.7 s   | C major  | 16th arpeggio over side-chain pumping supersaw chords; made to play over a ducked battle track |

All melodies and progressions are original to this project.

## Sound effects

Peak levels are set per sound. Very frequent sounds and UI sounds are quieter. The 21 data-driven cannons reuse these shot
sounds at other pitches (`SPEC_SFX` in `game/render/battle_view.gd`); beam cannons use `laser_loop`.

| Name | Length | Peak | Description |
|------|--------|------|-------------|
| shot_blaster | 70 ms | -9 | soft punchy "pew" (soft attack, no highs) |
| shot_spread | 80 ms | -9 | airy triple "fft" |
| laser_loop | 1.0 s | -6 | humming beam, exactly periodic loop |
| shot_ricochet | 120 ms | -6 | whirring disc "vwip" |
| shot_rocket | 250 ms | -4 | pop and small rocket whoosh |
| shot_gatling | 50 ms | -10 | tiny dry tick for the six-barrel stream |
| shot_tesla | 220 ms | -6 | electric crack over a short buzz |
| shot_plasma | 300 ms | -6 | soft whoomp with a wobbling glow tail |
| shot_frost | 160 ms | -8 | crystalline ping with an icy hiss |
| hit_soft | 50 ms | -10 | squishy jelly "thup" |
| hit_shell | 70 ms | -7 | crystal tick |
| hit_metal | 90 ms | -7 | small metallic ping |
| split | 260 ms | -4 | wet bouncy "gloop" |
| pop_small | 200 ms | -4 | cute wet splat pop |
| pop_big | 450 ms | -3 | juicy splat with bassy bounce |
| coin | 120 ms | -5 | bright two-note blip (C6 to G6); safe to pitch up |
| coin_burst | 600 ms | -3 | shower of coin blips |
| gem | 400 ms | -3 | sparkling chime |
| powerup | 600 ms | -3 | rising magical sweep |
| shield_up | 500 ms | -3 | soft bubble shield forming |
| shield_break | 400 ms | -3 | glassy bubble pop |
| freeze | 700 ms | -3 | icy crystalline shimmer |
| bomb | 900 ms | -3 | chunky cartoon boom |
| magnet | 500 ms | -4 | magnetic "vwoom" swell |
| fever_start | 1.2 s | -3 | rising arpeggio, whoosh and chord |
| combo | 150 ms | -5 | short bright tick |
| dash | 250 ms | -4 | fast whoosh |
| rover_hit | 450 ms | -3 | cartoon bonk and robot "oof" bleep |
| heart_lost | 500 ms | -4 | sad two-note boop |
| super_ready | 600 ms | -3 | sparkly ready chime |
| super_beam | 1.6 s | -3 | charge-up and big laser blast |
| super_freeze | 1.2 s | -3 | ice nova burst |
| super_meteor | 1.8 s | -3 | three whistles and impacts |
| boss_roar | 1.5 s | -3 | wobbly formant growl with gloopy texture |
| boss_warning | 600 ms | -3 | "bwee-bwee" alert |
| boss_hit | 200 ms | -4 | heavy squelch thud |
| boss_defeat | 2.5 s | -3 | mega splat, droplets and sparkle tail |
| portal_open | 700 ms | -3 | cosmic rift shimmer |
| level_start | 900 ms | -3 | whoosh and bright "go!" chime |
| win_fanfare | 2.5 s | -3 | major-key brass and bells jingle |
| lose_sting | 1.6 s | -4 | gentle descending "aww" |
| star_1 / star_2 / star_3 | 500 ms | -3 | dings on C6 / E6 / G6 |
| ui_tap | 60 ms | -8 | soft rounded pop |
| ui_back | 60 ms | -10 | softer, lower tap |
| ui_tab | 90 ms | -8 | light bubbly switch |
| ui_open / ui_close | 250 / 220 ms | -7 | panel swoosh up / down |
| ui_error | 250 ms | -9 | soft double buzz |
| upgrade | 700 ms | -3 | rising chime with sparkle |
| purchase | 600 ms | -3 | synth-bell "ka-ching" |
| chest_open | 1.2 s | -3 | wooden creak, lid thunk and magic burst |
| unlock | 600 ms | -3 | lock clicks and chime |
| reward_claim | 800 ms | -3 | celebratory sparkle |
| countup | 40 ms | -11 | tiny tick |
| splash_logo | 1.6 s | -3 | jelly "boing" sequence for the logo letters |

## Size

The SFX come to about 2.8 MB and the music to about 31 MB of WAV (33.9 MB in total). That's because
254 s of 32 kHz stereo 16-bit audio is about 31 MB at the required loop lengths. Godot compresses the
files at import (QOA or Ogg), so the size in the APK is much smaller.
