d# Tutorial 04: Corridors & Modern Lighting

The ship and the targets from tutorial 03, but no longer in one box: a **loop of tunnels** that
goes up, around and back down again, built from **reusable pieces** on a grid. One of the pieces
is a 3D model **imported from a file** (glTF), the way models from Blender come into Godot.
And the level is lit the "modern" way: **global illumination** (light bounces), glowing materials
that light their surroundings, **volumetric fog**, reflections and bloom. Keys 1 to 5 switch these
effects on and off, so you can see what each one adds and what it costs.

---

## 1. How to open and run it

1. Start Godot, click **Import**, choose `C:\Work\Game001\tutorials\04_corridors_lighting\project.godot`.
2. Press **F5**.

| Input | Action |
|---|---|
| **Left mouse** | Fire (hold for automatic fire) |
| **Mouse** / **Arrow keys** | Pitch and yaw |
| **Q / E** | Roll left / right |
| **W / S, A / D** | Thrust forward / back, strafe left / right |
| **Space / Ctrl or C** | Strafe up / down |
| **Shift** | Boost |
| **F** | Headlight on/off |
| **1** | Global illumination (SDFGI) on/off |
| **2** | Volumetric fog on/off |
| **3** | Glow (bloom) on/off |
| **4** | SSAO (ambient occlusion) on/off |
| **5** | SSR (screen-space reflections) on/off |
| **R** | Restart |
| **Tab** | Free / capture the mouse |
| **Esc** | Quit |

The route: from the start room fly **north** (straight ahead) to a red room, **up** the shaft to a
blue room, **east** to the green steam room, **south**, **down** a second shaft and **west**
back to the start. Six targets are spread along the way, and an ammo pickup floats in the
first shaft.

Things to try:
- In a tunnel, press **1**. Almost everything goes black except the glowing strips. Press 1 again
  and wait a second: the light comes back. Section 3 explains why.
- Fly into the steam room with fog on, then press **2**.
- Look at the floor in front of a glowing junction corner, then press **5**. Then, with SSR on,
  slowly pitch down so the glowing corner leaves the screen: its reflection fades away too.
- Watch the **FPS** line while you toggle things.

---

## 2. The scene tree

```
main.tscn
Main (Node3D)                         + main.gd (score, unchanged from 03)
├── WorldEnvironment                  ALL the lighting effects are settings in its Environment
├── LightingPanel (Node)              + lighting_panel.gd: keys 1-5, FPS display
├── Level (Node3D)
│   ├── Junctions
│   │   └── J0_Start, J1, J2, J3_Steam, J4, J5      instances of pieces/junction.tscn
│   ├── Corridors
│   │   └── Corridor1 ... Corridor10                instances of assets/corridor.gltf (!)
│   └── SteamFog (FogVolume)          thick fog, only inside J3_Steam
├── Targets / Target1 ... Target6     as in 03
├── Pickup, Projectiles, Ship         as in 03
└── HUD                               + LightingLabel (top left)

pieces/junction.tscn
Junction (Node3D)                     + junction.gd (a @tool script)
├── Shell (CSGCombiner3D)
│   ├── Outer                         10 m box
│   ├── Inner                         9 m box, subtracted: the room
│   ├── TrimNE, TrimNW, TrimSE, TrimSW    glowing strips in the four corners
│   └── HoleNorth ... HoleDown        octagons, subtracted; hidden = wall stays closed
└── Lamp (OmniLight3D)

assets/corridor.gltf                  (how Godot imports it; open it to see)
Corridor (Node3D)
├── Tunnel (MeshInstance3D)           called "Tunnel-col" in the file
│   └── StaticBody3D                  made by the importer because of "-col"
│       └── CollisionShape3D
└── LightStrips (MeshInstance3D)
```

---

## 3. Core concepts

### Building levels from pieces on a grid
Tutorial 02 and 03 had one CSG room. A real level is built from a **kit** of pieces that fit
together, like LEGO. The rules of this kit:

- Everything lives on a **10 m grid**. A junction fills one 10×10×10 cell; a corridor segment
  fills one cell too (10 m long).
- Every opening has the **same shape**: an octagon, 5 m across. Any corridor end fits any
  junction opening.
- A corridor runs along **Z**. For other directions you only rotate it: 90° around Y for east-west,
  90° around X for up-down. Select `Corridor4` and look at its Rotation in the Inspector.

Because every piece is a scene, you build the level by **instancing** (tutorial 03): drag
`pieces/junction.tscn` or `assets/corridor.gltf` from the FileSystem dock into the viewport.

To place pieces exactly on the grid, use **snapping**: in the 3D viewport toolbar, click the
magnet icon ("Use Snap", or press **Y**), then *Transform > Configure Snap...* and set
*Translate Snap* to 10 (or 5 for half steps). Now dragging a piece jumps in 10 m steps.

Descent-style games have always been built like this: rooms (cubes) joined at their sides.

### Imported assets: glTF
`assets/corridor.gltf` is a 3D model in **glTF**, the standard exchange format for 3D (Blender
exports it with *File > Export > glTF 2.0*). This one was made by a little script in
`tools/` that plays the part of Blender, so you don't need Blender for this tutorial. Open
`corridor.gltf` in a text editor: it's JSON. You'll find the node names and three materials.
The actual triangle data is in `corridor0.bin`.

What happens when Godot sees such a file:

```
assets/corridor.gltf  ──(importer + settings in corridor.gltf.import)──►  .godot/imported/....scn
   your source file          committed to git                               generated, ignored by git
```

- The **source file** stays untouched. Godot converts it into its own format in `.godot/`
  (that's why `.godot/` is in `.gitignore`: it can always be rebuilt).
- The **`.import` file** next to it holds the import settings. It belongs in git: it's part of
  how the asset should look.
- The result behaves like a **scene**: you can instance it, as main.tscn does ten times.
- When the source file changes (say you re-export from Blender), Godot re-imports it
  automatically, and all ten corridors update.

**Double-click `corridor.gltf`** in the FileSystem dock to open the *Advanced Import Settings*.
Two settings matter here:

**1. Name suffixes make collision.** The mesh is called `Tunnel-col` in the file. The suffix
`-col` tells the importer: "build a static collision body from this mesh". That's the
`StaticBody3D` in the scene tree above. So the 3D artist decides in Blender what is solid, just
by naming. Other suffixes: `-colonly` (only collision, no visible mesh: invisible walls),
`-convcol` (a simpler convex shape), `-noimp` (skip this node). `LightStrips` has no suffix:
the ship flies right under it. The generated body is on layer 1, "world", so the ship and the
bullets hit it like any wall.

**2. Materials can be replaced by your own.** In the file the materials are just colors. In
the import settings (*Materials* tab) each one has **Use External** turned on and points to a
`.tres` in `materials/`. Our materials replace the file's ones on import. This is the usual
workflow: the model brings the shape, Godot materials bring the look, and you tune them in
Godot without going back to Blender.

### CSG or meshes?
The junctions are still CSG (like the room in tutorial 02), the corridors are a mesh.
- **CSG** is great for **blocking out** a level quickly and for pieces you want to change by
  settings (like the holes here). But Godot recalculates the shape whenever something changes,
  and the result is a bit heavier to draw.
- **Meshes** (from Blender, or baked from CSG) are what finished levels use.
- You can turn CSG into a mesh at any time: select a CSG root such as `Shell`, then
  *CSG > Bake Mesh Instance* and *Bake Collision Shape* in the viewport toolbar.

### @tool: scripts that run in the editor
`junction.gd` starts with `@tool`. That makes it run **in the editor too**, not only in the
game. Select `J1`, tick `Open West` in the Inspector, and the hole appears right away in the
viewport. (Untick it again, or it opens into nothing.)

How it works:
```gdscript
@export var open_north := false:
	set(value):           # a SETTER: runs every time the value changes, Inspector included
		open_north = value
		_update()         # show or hide the matching HoleNorth
```
Java analogy: the property with its setter is like a JavaBean property with `setOpenNorth()`,
and the editor calls it, like a GUI builder calling setters on a bean at design time.

Two things to know:
- The setters also run while the scene is **loading**, before the children exist. That's what
  `if not is_node_ready(): return` guards against; `_ready()` then catches up.
- After editing a `@tool` script, Godot only uses the new code after you save it and
  reopen the scene (*Scene > Reload Saved Scene*). And a bug in a tool script runs in your editor,
  so keep tool scripts small.

### Materials: PBR
Godot's `StandardMaterial3D` is a **PBR** material (physically based rendering): instead of
"paint this color", you describe what the surface **is made of**, and the renderer works out how
light behaves on it. Open `materials/tunnel_wall.tres`:

| Property | Means | Here |
|---|---|---|
| Albedo | the base color, without any lighting | grey |
| Metallic | 0 = plastic, stone, paint; 1 = bare metal (reflects in its own color) | 0.5 |
| Roughness | 0 = mirror, 1 = completely matte | a noise texture: patchy |
| Normal map | fakes small bumps: light and shadow without extra triangles | a noise texture |
| Emission | the surface glows by itself (`light_strip.tres`) | |

Two tricks in the wall material:
- The textures are **NoiseTexture2D**: generated by Godot, no image files needed. Click one to
  play with its settings.
- **Triplanar, world space** (*UV1 > Triplanar*, *World Triplanar*): the texture is projected
  from the X, Y and Z directions in **world** coordinates, ignoring the model's own UVs. That's
  why the pattern continues seamlessly from a corridor into a junction, although one is a mesh
  and the other CSG.

A material is a **Resource**, and resources are **shared**: all ten corridors and all six junctions
use the very same `tunnel_wall.tres`. Change its albedo once, everything changes. Java analogy:
many objects holding a reference to the same mutable object. (To change one piece only you'd need
its own copy of the material: right-click > *Make Unique*.)

### Global illumination: light that bounces
Real light bounces: a red wall throws red light on the floor next to it, a lit room spills light
into a dark corridor. Plain real-time lighting only calculates **direct** light: from a light
source straight to a surface. Everything that comes from a bounce is **indirect light**, and
calculating it is called **global illumination** (GI).

Press **1** in a tunnel to see the difference. Without GI:
- The tunnels are almost black, although they have glowing strips. **Emission makes a surface
  glow, but it does not light anything else.** Only GI turns glowing surfaces into light sources.
- The junction lamps light their room, but no light reaches into the corridors.

With GI on, the strips light the tunnel, each room's colored lamp spills into the corridors
(fly from the red room toward the start and watch the walls change color), and the glowing corner
trims light up the rooms.

This project uses **SDFGI** (*Environment > SDFGI*), one of Godot's three GI systems:

| | SDFGI | VoxelGI | LightmapGI |
|---|---|---|---|
| How | builds a rough 3D copy of the level around the camera while you play | you **bake** a box-shaped area in the editor | you **bake** light into textures in the editor |
| Moving lights, changing level | yes | lights yes, level no (bake again) | no (static only) |
| Quality / speed | medium / heavy | good / medium | best / cheapest at runtime |
| Good for | quick results, big levels, prototyping | indoor areas | finished, static levels |

SDFGI needs no preparation, which is why it's used here. It needs a moment after it's switched on
or when you move far, and it works only with the *Forward+* renderer. For the final game, with
static tunnels, **LightmapGI** is a strong candidate (exercise 4 tries VoxelGI).

Related: **SSIL** (screen-space indirect lighting) is a cheap extra bounce that only uses what's
visible on screen, and **ReflectionProbe** nodes capture reflections for one area.

### Fog: global and local
Two kinds of volumetric fog, both in 3D space (not a flat filter over the picture):

- **Global** fog: *Environment > Volumetric Fog*, density 0.01: a thin haze everywhere. It catches
  the light of every lamp, so lights get a soft glow around them. Turn on your headlight (**F**)
  in a tunnel: the beam is visible in the haze. Every light has a `Volumetric Fog Energy`
  setting for how strongly it shows in fog.
- **Local** fog: a `FogVolume` node, here `SteamFog`: a 9 m box of thick, green-tinted fog that
  fills only the steam room. Its look comes from a **FogMaterial**: density, color, `Edge Fade`
  (soft borders) and a 3D noise texture for a wispy, uneven fog.

Fog costs performance in proportion to the screen resolution, and "volumetric" means it can
only be seen where light hits it.

### The rest of the Environment: post-processing
These run after the 3D scene has been drawn, on the finished image:

- **Tonemapping** (*Tonemap*, mode ACES): the renderer calculates in HDR, where brightness has
  no upper limit (a light strip can be 6 times "white"). Tonemapping squeezes this into what a
  screen can show, like a camera's exposure.
- **Glow** (key 3): everything brighter than a threshold bleeds light into its surroundings
  (bloom). That's what makes the strips look *bright* instead of just white.
- **SSAO** (key 4): darkens creases and corners where light hardly gets in. Most visible where
  the ribs meet the wall.
- **SSR** (key 5): reflections, calculated from what is **on screen**. Cheap, but anything off
  screen can't be reflected, which you saw in the experiment above.

### What does it cost?
The panel shows **FPS** (frames per second). Toggle each effect and watch the number. Note:
with **V-Sync** on (the default) the FPS can never go above your monitor's refresh rate (60, 144,
240...). To see the real cost, temporarily turn it off: *Project Settings > Display > Window >
V-Sync Mode* = Disabled. For a multiplayer shooter, a steady high frame rate matters more than
every effect.

---

## 4. Things to look at

1. Open `assets/corridor.gltf` in a text editor and find `"Tunnel-col"`. Then double-click it in
   Godot's FileSystem dock (*Advanced Import Settings*) and look at the tree on the left and the
   *Materials* tab.
2. Open `pieces/junction.tscn` and select `Shell`. Select `HoleNorth` and tick its **Visible**
   checkbox (the eye icon in the Scene dock): the hole opens. Don't save that.
3. In `main.tscn`, select `J2` and change `Lamp > Lamp Color`. The room and the corridors next
   to it change color, right in the editor: the viewport uses the scene's WorldEnvironment, SDFGI included.
4. Select `WorldEnvironment` and open its Environment. Find SDFGI, Glow, Volumetric Fog. Change
   `Volumetric Fog > Density` to 0.05 while the game runs (the Inspector also edits the running game
   if you select nodes in the **Remote** tree).
5. Open `materials/tunnel_wall.tres`, set Metallic to 1 and Roughness to 0.1. Run, fly. Set them back.
6. Select `SteamFog`, change its material's `Density` and `Albedo`.

---

## 5. Exercises

Try first, ask me for hints if you're stuck. Tell me when you're done and I'll review with `git diff`.

**Exercise 1: Extend the level** *(easy, modular building)*
The start room has closed walls on its south, west, up and down sides. Add a new branch: at least
two corridor segments and one new junction, with a target at the end.
*Hint: turn on snapping (10 m). The start room is at (0, 0, 0), so the first corridor going south
sits at (0, 0, 10). Don't forget to open the wall on both junctions.*

**Exercise 2: A flickering lamp** *(easy)*
Make one junction lamp flicker like a broken light.
*Hint: a small script on the junction (or a new node with an `@export var light: OmniLight3D`),
changing `light_energy` in `_process`. Random values every frame look nervous; try
`FastNoiseLite.get_noise_1d(time)` for smooth, irregular changes, or occasionally drop to 0
for a few frames. Is this something that has to be in `_physics_process`?*

**Exercise 3: Danger rooms** *(medium, @tool + materials)*
The steam room should have **red** corner trims; all other rooms keep the cyan ones.
*Hint: changing `light_strip.tres` changes every room (shared resource!). Give `junction.gd` a new
`@export var trim_material: Material` with a setter, and have `_update()` set it as the
`material` of the four `Trim*` nodes. Then create a red copy of the material. Does your new
setting show up in the editor right away? (Remember `@tool`.)*

**Exercise 4: Baked GI with VoxelGI** *(medium)*
Compare SDFGI with VoxelGI. Add a `VoxelGI` node to `Main`, make its box cover the whole level,
click *Bake VoxelGI* in the viewport toolbar, and turn SDFGI off in the Environment.
How does it look? What happens to the FPS? What happens after you move a corridor (without baking again)?
*Hint: the level spans from about (-5, -5, -35) to (35, 25, 5). `Subdiv` sets the quality.
Baking stores its data in a file: save it next to main.tscn when Godot asks.*

**Exercise 5: A corridor with a real lamp** *(medium, inherited scenes)*
Make a second corridor piece that also contains a real `OmniLight3D` (no shadows, small range), and
use it for some of the corridors. With GI off (key 1), those corridors should no longer be dark.
*Hint: right-click `corridor.gltf` > **New Inherited Scene**. An inherited scene is the imported
model plus your additions (Java analogy: a subclass). Save it as `pieces/corridor_lit.tscn`. If
the model changes later, your piece gets the change too. To swap a placed corridor, drag in the new piece and give it the old one's transform
(right-click the *Transform* property in the Inspector > Copy, then Paste on the new one), then delete the old one.*

---

## Files

```
04_corridors_lighting/
├── project.godot          settings, input map (new: toggle_gi ... toggle_ssr on keys 1-5)
├── main.tscn              the level, environment, ship, targets, HUD
├── pieces/
│   └── junction.tscn      a cube room with switchable openings (CSG)
├── assets/
│   ├── corridor.gltf      the imported corridor model (JSON part)
│   ├── corridor0.bin      its triangle data
│   └── corridor.gltf.import   import settings: external materials (committed!)
├── materials/
│   ├── tunnel_wall.tres   PBR wall: noise normal and roughness maps, world triplanar
│   ├── tunnel_rib.tres    darker metal for the ribs
│   └── light_strip.tres   emissive light strips (also the junction corners)
├── target.tscn, bullet.tscn, explosion.tscn, pickup.tscn    from tutorial 03
├── scripts/
│   ├── junction.gd        @tool: opens walls, sets the lamp
│   ├── lighting_panel.gd  keys 1-5 and the FPS display
│   └── main.gd, ship.gd, bullet.gd, target.gd, explosion.gd, pickup.gd   from tutorial 03
├── tools/
│   └── make_corridor.gd   generates corridor.gltf (stands in for Blender; optional reading)
└── README.md              this file
```
