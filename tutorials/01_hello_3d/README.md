# Tutorial 01: Hello 3D

A small lit 3D scene with a few objects and a camera you can fly around.
Goal: learn how Godot is put together before we build anything game-like.

---

## 1. How to open and run it

1. Start `C:\Work\Godot\Godot_v4.7.2-stable_win64.exe`. The **Project Manager** opens.
2. Click **Import**, browse to `C:\Work\Game001\tutorials\01_hello_3d\project.godot`, then **Open/Edit**.
3. In the editor, press **F5** (or the ▶ button at the top right) to run the game.

**Controls in the running game**

| Key | Action |
|---|---|
| Hold **right mouse button** + move mouse | Look around |
| **W A S D** | Move forward / left / back / right |
| **E** or **Space** / **Q** or **Ctrl** | Up / down |
| **Shift** | Move faster |
| **Esc** | Quit |

---

## 2. A quick tour of the editor

- **Scene dock** (top left): the *node tree* of the open scene. Click a node to select it.
- **FileSystem dock** (bottom left): the project's files. `res://` = the project folder.
- **Viewport** (center): the 3D view. Navigate it like the game camera: hold right mouse button + WASD.
- **Inspector** (right): all properties of the selected node. Change something and the viewport updates immediately.
- **Script editor**: click the scroll icon next to a node, or double-click a `.gd` file.
- Top center: switch between **2D / 3D / Script** workspaces.

---

## 3. Core concepts (with Java analogies)

### Nodes and the scene tree
Everything in Godot is a **node**: a camera, a light, a mesh, a sound player.
Each node type does *one* thing. You build objects by **composing nodes in a tree**, not by
writing deep class hierarchies. Here is this project's tree (`main.tscn`):

```
Main (Node3D)                     root of the scene
├── WorldEnvironment              sky, ambient light, post-processing
├── Sun (DirectionalLight3D)      sunlight, casts shadows
├── Floor (MeshInstance3D)        a flat plane
├── SpinningCube (MeshInstance3D) + spinner.gd
├── ChromeSphere (MeshInstance3D)
├── GoldTorus (MeshInstance3D)    + spinner.gd (different settings!)
├── OrbPivot (Node3D)             + spinner.gd: an invisible rotating "arm"
│   └── Orb (Node3D)              + bobber.gd: moves up and down
│       ├── OrbMesh               the glowing ball
│       └── OrbLight              a blue point light
└── Camera (Camera3D)             + free_camera.gd
```

A **scene** is a saved node tree (`.tscn`). Scenes can be placed inside other scenes
like reusable components. Later, "Ship", "Laser" and "Level" will each be their own scene.
`.tscn` files are plain text, so open `main.tscn` in a text editor and compare it with the tree above.

### Transforms and parent/child
Every 3D node has a **transform**: position, rotation and scale, *relative to its parent*.
Look at the orb: `OrbPivot` sits at the center and only rotates. `Orb` is placed 5 m to
the side **in the pivot's local space**, so as the pivot turns, the orb circles around.
`bobber.gd` meanwhile moves the orb up and down. The light is a child of the orb, so it simply follows.
Combining simple local motions this way is used everywhere: a gun mounted on a ship, a turret on a wall.

Godot's coordinates: **Y is up, -Z is forward, +X is right**, and 1 unit = 1 meter.

### Scripts and the game loop
A script `extends` a node type and adds behavior. That's like subclassing, but you *attach*
the script to a node instance. The same `spinner.gd` drives the cube, the torus and the orb pivot.

The engine calls methods on your script (similar to lifecycle callbacks in a Java web framework):

| Method | When | Used in |
|---|---|---|
| `_ready()` | once, when the node enters the scene | `bobber.gd`, `free_camera.gd` |
| `_process(delta)` | **every frame** (~60+ times per second) | all three scripts |
| `_unhandled_input(event)` | when an input event happens | `free_camera.gd` |

This is the big mental shift from web development. Nothing waits for a request. The world
is simulated continuously, frame after frame. `delta` is the time since the last frame in
seconds; multiplying speeds by it keeps motion independent of frame rate.

### `@export` = editable in the Inspector
Variables marked `@export` show up in the Inspector. Select `GoldTorus` and you'll see
*Rotation Speed Deg* set to a different value than on the cube. Designers tweak values
without touching code.

### Input map: actions, not keys
The code asks `Input.is_action_pressed("boost")`, never "is Shift pressed?".
Actions are mapped to keys or gamepad buttons in **Project > Project Settings > Input Map**.
Players can rebind keys and you can add gamepad support without changing any code.

### Looks: environment, lights, materials
- **WorldEnvironment**: sky, ambient light, *tonemapping* (how HDR brightness maps to
  your screen), *glow* (bloom around bright things), *SSAO* (soft shadows in corners).
- **Lights**: `DirectionalLight3D` (sun, infinitely far), `OmniLight3D` (bulb), `SpotLight3D` (cone).
- **Materials** (`StandardMaterial3D`) use *PBR* (physically based rendering):
  `albedo` = base color, `metallic` = metal or not, `roughness` = blurry vs. mirror-like
  reflections, `emission` = glows by itself. Compare the chrome sphere (metallic 1, roughness 0.08)
  with the red cube (metallic 0, roughness 0.4).

---

## 4. Things to look at

1. Run the game and fly close to the chrome sphere. It reflects the sky and the orb.
2. Click each node in the Scene dock and browse its Inspector.
3. Open the three scripts in `scripts/` and read them. They're short and commented.
4. While the game runs, switch the Scene dock to **Remote** (tab at its top). You now see the *live*
   tree of the running game and can change values in the Inspector while it runs.

---

## 5. Exercises

Do them in order. Each builds on concepts from above. Try first, and ask me for hints if you're stuck.
When you're done, tell me and I'll look at what you changed with `git diff`.

**Exercise 1: Tweak in the Inspector** *(easy)*
Make the red cube spin much faster and around a different axis, using only the Inspector, no code.
Then make the orb circle the *other* way round.

**Exercise 2: Add your own object** *(easy)*
Add a new `MeshInstance3D` to `Main` (right-click Main > Add Child Node). Give it a `CylinderMesh`,
a new `StandardMaterial3D` with a color of your choice, move it somewhere visible, and attach
`bobber.gd` to it (drag the script onto the node). Give it a different `frequency`.

**Exercise 3: A moon for the orb** *(medium, about transforms)*
Make a small second ball that circles *around the orb* while the orb circles the center.
Hint: you need a new pivot node somewhere in the tree. Where does it have to go?

**Exercise 4: Lighting mood** *(medium)*
Make it night: turn the Sun down to almost nothing and lower the sky's brightness. Then:
- Toggle **Glow** in the WorldEnvironment off and on and see what changes.
- Turn on **SDFGI** (real-time global illumination: light bounces off surfaces) and **Volumetric Fog**.
- Add one or two more `OmniLight3D`s in different colors.

This dark, colored-light look is close to what a 6DoF game in tunnels will need.

**Exercise 5: Write code** *(harder)*
In `free_camera.gd`:
- (a) Add a new input action `reset_camera` (key **R**) in the Input Map. When pressed, the camera
  jumps back to its starting position and rotation. *Hint: remember the start transform in `_ready()`;
  also think about `_yaw` and `_pitch`.*
- (b) Make the **mouse wheel** increase or decrease `move_speed`. *Hint: the wheel arrives as an
  `InputEventMouseButton` with `MOUSE_BUTTON_WHEEL_UP` / `MOUSE_BUTTON_WHEEL_DOWN`.*

---

## Files

```
01_hello_3d/
├── project.godot        project settings (name, main scene, input map, renderer)
├── main.tscn            the scene (text format)
├── scripts/
│   ├── free_camera.gd   fly camera
│   ├── spinner.gd       rotate continuously
│   └── bobber.gd        move up/down on a sine wave
└── README.md            this file
```
`.godot/` (hidden cache) and `*.uid` files are created by Godot. The cache is not committed to git;
the `.uid` files are, because Godot uses them to keep references stable.
