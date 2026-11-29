#!/usr/bin/env python3
"""Copies the art, fonts and menu sounds the native (Jetpack Compose) menus need from the Godot project
into Android resources. Run after changing art or sounds:

  python3 tools/sync_native_assets.py

- res/drawable-nodpi/  paper icons (pi_*), avatars (pa_*), Zippy (pz_*), logo (p_logo*), rover/cannon/pet
                       sprites for Home and Garage (pr_*, pc_*, pp_*), paper textures (pu_*)
- res/font/            fredoka.ttf, nunito.ttf
- res/raw/             menu sounds (WAV) and the menu music (AAC via macOS afconvert)
- res/drawable-nodpi/pb_planet_N.webp  small day-time previews of the 8 planet backdrops (Shop planet themes)
- assets/sprites_manifest.json  anchors for assembling rover + cannon + wheels
"""
import os
import shutil
import subprocess

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
G = os.path.join(ROOT, "game", "assets")
RES = os.path.join(ROOT, "app", "src", "main", "res")
ASSETS = os.path.join(ROOT, "app", "src", "main", "assets")
NODPI = os.path.join(RES, "drawable-nodpi")
FONT = os.path.join(RES, "font")
RAW = os.path.join(RES, "raw")

MENU_SFX = ["ui_tap", "ui_back", "ui_open", "ui_close", "ui_tab", "ui_error", "coin_burst", "unlock", "purchase",
            "upgrade", "reward_claim", "chest_open", "star_1", "star_2", "star_3", "countup", "gem", "coin"]


def res_name(s):
    return "".join(c if c.isalnum() else "_" for c in s.lower())


def copy_dir(src, prefix):
    n = 0
    d = os.path.join(G, "sprites", src)
    for f in sorted(os.listdir(d)):
        if f.endswith(".png"):
            shutil.copyfile(os.path.join(d, f), os.path.join(NODPI, prefix + res_name(f[:-4]) + ".png"))
            n += 1
    return n


def main():
    for d in (NODPI, FONT, RAW, ASSETS):
        os.makedirs(d, exist_ok=True)
    # clear our previous copies (prefixed) so removed art does not linger
    for f in os.listdir(NODPI):
        if f.split("_")[0] in ("pi", "pa", "pz", "pr", "pc", "pp", "pk", "pu", "pb", "ps") or f.startswith("p_logo"):
            os.remove(os.path.join(NODPI, f))
    counts = {
        "icons": copy_dir("icons", "pi_"),
        "avatars": copy_dir("avatars", "pa_"),
        "zippy": copy_dir("zippy", "pz_"),
        "rovers": copy_dir("rovers", "pr_"),
        "cannons": copy_dir("cannons", "pc_"),
        "sides": copy_dir("sides", "ps_"),
        "pets": copy_dir("pets", "pp_"),
        "pickups": copy_dir("pickups", "pk_"),
    }
    shutil.copyfile(os.path.join(G, "sprites", "logo", "logo.png"), os.path.join(NODPI, "p_logo.png"))
    shutil.copyfile(os.path.join(G, "sprites", "logo", "logo_sub.png"), os.path.join(NODPI, "p_logo_sub.png"))
    ui = os.path.join(G, "ui")
    for f in sorted(os.listdir(ui)):
        if f.endswith(".png") and (f.startswith("hills_") or f == "paper_grain.png"):
            shutil.copyfile(os.path.join(ui, f), os.path.join(NODPI, "pu_" + res_name(f[:-4]) + ".png"))
    # planet previews: the arena's horizon and ground from each day backdrop (image y 2070 = ground line)
    from PIL import Image
    for i in range(8):
        src = os.path.join(G, "backdrops", "p%d_0.webp" % i)
        if os.path.exists(src):
            im = Image.open(src).convert("RGB").crop((250, 1250, 1150, 2250)).resize((240, 266), Image.LANCZOS)
            im.save(os.path.join(NODPI, "pb_planet_%d.webp" % i), "WEBP", quality=82, method=6)
    shutil.copyfile(os.path.join(G, "sprites", "manifest.json"), os.path.join(ASSETS, "sprites_manifest.json"))
    shutil.copyfile(os.path.join(G, "fonts", "Fredoka.ttf"), os.path.join(FONT, "fredoka.ttf"))
    shutil.copyfile(os.path.join(G, "fonts", "Nunito.ttf"), os.path.join(FONT, "nunito.ttf"))
    sfx = os.path.join(G, "audio", "sfx")
    for name in MENU_SFX:
        src = os.path.join(sfx, name + ".wav")
        if os.path.exists(src):
            shutil.copyfile(src, os.path.join(RAW, "sfx_" + name + ".wav"))
    music = os.path.join(G, "audio", "music", "music_menu.wav")
    out = os.path.join(RAW, "music_menu.m4a")
    if not os.path.exists(out) or os.path.getmtime(out) < os.path.getmtime(music):
        subprocess.run(["afconvert", "-f", "m4af", "-d", "aac", "-b", "128000", music, out], check=True)
    print("synced:", counts, "+ logo, textures, fonts, %d sounds, menu music" % len(MENU_SFX))


if __name__ == "__main__":
    main()
