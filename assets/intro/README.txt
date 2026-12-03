Animated pixel art by Frakassets - https://frakassets.itch.io/

Free Space Shooter Pack: 10 animated sprites for a space game, 10
different designs: three player ships, a pirate, a hive moth and a laser
cube to shoot, a gun turret, a ringed planet, a shield cell pickup and an
explosion. Transparent PNG sprite sheets in 2 sizes (16 and 32 px; the
megapack adds 64 px), seen from above and from the side. Play them at 12
frames per second.

Scale: 3 pixels a metre at the 32px size (a 12 m fighter is about 36 px
long), 1.5 at 16px. The ships and enemies are drawn at that one scale;
the planet at 6 px a metre (124 px wide at 32px), the shield cell at a
pickup's 9.3, the explosion sized to a ship. Each sprite's cell is its
own size (the .json gives it).

What is in it (each sprite has its own folder):
  Player ships   arrow-interceptor, sparrow-mk3, shade-fighter
  Enemies        pirate-corsair, hive-moth, laser-cube,
                 twin-cannon-turret
  Environment    ringed-planet
  Pickup         shield-cell
  Effect         explosion-medium

The Space Shooter Megapack has 145 designs in 150 sprites: 23 player
ships, allies and transports, three enemy factions with turrets and
mini-bosses, 8 bosses, planets, asteroids, black holes and stations,
pickups, projectiles and simulated effects:
https://frakassets.itch.io/space-shooter-megapack

Animations, one row per animation and heading:
  Ships and enemies
    Fly        8 frames, looping (the laser cube 12; the turret plays
               Idle, 12): engines burning, wings beating
    Fire       6 frames, looping: a muzzle flash at every gun
    Hurt       4 frames: a jolt, a flash and sparks
    Destroyed  12 frames, once: an explosion, the ship breaking apart;
               the last frame is empty (remove the sprite after it)
  ringed-planet     Idle, 64 frames, looping: the planet turning
  shield-cell       Idle, 16 frames, looping
  explosion-medium  12 frames, once: starts drawn, ends empty

Headings (top-down): the ships and enemies 32 (d0 = nose down the
screen, then turning counter-clockwise, 11.25 degrees each; d16 = nose
up, for a vertical shoot 'em up); the rest one.
Angles:
  top-down   seen straight from above
  side       seen from the side, a little from above, nose to the right:
             for a horizontal shoot 'em up

File names: <item>_<size>_<angle>_<outline>_<layer>.png
  size     16px or 32px
  angle    top-down or side
  outline  outline (dark outer border) or no-outline
  layer    lit     the item, lit and shaded, without its shine
           shine   the shine alone, to draw over lit: highlights and glints
           glow    the glowing parts alone, to draw over lit with additive
                   blending or bloom: engines, flames, lights, cores
           unlit   flat colours, to light yourself
  Draw lit, then shine and glow over it, for the finished look.
  And for each size and angle:
  <item>_<size>_<angle>_normal.png  the normal map, for 2D lights
  <item>_<size>_<angle>_lines.png   the outline alone, to recolour or fade
  <item>_<size>_<angle>_shadow.png  a contact shadow to draw under it
  <item>_<size>_<angle>.json        every frame's place, animation, heading
                                    and pivot (Aseprite's JSON hash, with
                                    frame tags)

How to use
----------
1. Unzip. Each sprite has its own folder.
2. Pick a sheet (see the file names above). For a ship that turns, show
   the row of the heading nearest its angle: 32 rows of Fly cover a full
   turn.
3. Import:
   Godot 4    Default texture filter Nearest. AnimatedSprite2D > SpriteFrames >
              Add frames from sprite sheet: Horizontal = the columns, Vertical =
              the rows, then pick the cells of one row per animation; 12 FPS.
   Unity      Texture Type Sprite (2D and UI), Sprite Mode Multiple, Filter
              Point, Compression None. Sprite Editor > Slice > Grid By Cell
              Size (the cell size in the .json).
   GameMaker  Create Sprite > Import Strip Image, one row at a time; 12
              frames per second.
   Aseprite   Open the PNG with its .json beside it.
   Normal maps line up frame for frame with the sheets (Godot CanvasTexture,
   Unity Secondary Textures > _NormalMap).

Made with Pixor, the tool that turns 3D models into animated pixel-art
sprite sheets: every side, frame by frame, the same pixels every time.
Pay once, every pixel drawn by shaders, offline.
https://pixor.art/

Licence: CC BY 4.0 (LICENSE.txt): credit "Frakassets".

If you use these, a rating or a comment on the itch page helps a lot. Thank you!
