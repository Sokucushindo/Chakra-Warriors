# Character creator (preview)

A standalone character creator that runs in the browser. It is a preview: nothing in the game uses it yet.

**To try it:** open `character_creator.html` in a browser. It needs an internet connection, because it loads three.js and a
font from the web.

![The page](screenshots/page.jpg)

- Male and female base bodies with anime-style cel shading
- 32 sliders for build, torso, limbs, head, eyes, nose, mouth and age (8 to 80); clothes and hair follow the body
- 3 outfits, 3 hairstyles, hair and skin colours
- Starting builds, a Random button, save and load
- 8 poses and movements to preview
- **Export character (GLB)** saves the finished character with its clothes, skeleton and animations. An exported file can be
  loaded again to keep editing.

![Different builds and faces](screenshots/characters.jpg)
![Two characters at 8, 10, 12, 14, 16, 18, 20 and 56 years](screenshots/growing_up.jpg)

## Good to know

- The skeleton has the same 65 bone names as `godot/assets/anim/mannequin_f.glb` and `ual2.glb`.
- An exported character has a fixed shape. The sliders only work on this page.
- Characters under 18 are always dressed. With no outfit chosen they wear a T-shirt and shorts.
- Known issue: when crouching or sitting, the thighs can still poke slightly through the armour skirt.

## Credits

Skeleton and animations: Universal Base Characters and Universal Animation Library by Quaternius (CC0).
The page uses three.js (MIT).
