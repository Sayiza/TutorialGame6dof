# Tutorial 02: 6DoF Flight

A dark room with pillars, a glowing ring to fly through, and a ship you can steer in **all six
degrees of freedom**: move forward/back, left/right, up/down, and turn by pitch, yaw and roll.
This is the core movement of the game we want to build.

---

## 1. How to open and run it

1. Start Godot, click **Import**, choose `C:\Work\Game001\tutorials\02_6dof_flight\project.godot`.
2. Press **F5**. The mouse is captured right away (the cursor disappears).

| Input | Action |
|---|---|
| **Mouse** | Pitch (nose up/down) and yaw (nose left/right) |
| **Q / E** | Roll left / right |
| **Arrow keys** | Pitch and yaw by keyboard |
| **W / S** | Thrust forward / back |
| **A / D** | Strafe left / right |
| **Space / Ctrl or C** | Strafe up / down |
| **Shift** | Boost |
| **Tab** | Free the mouse (e.g. to click another window), Tab again to capture it |
| **Esc** | Quit |

Things to try: fly through the ring. Roll upside down and keep flying. Let go of all keys and
watch the ship drift to a stop. Fly into a wall at an angle and feel it slide.

---

## 2. The scene tree

```
Main (Node3D)
├── WorldEnvironment              dark background, glow, volumetric fog
├── Level (CSGCombiner3D)         the room, built from boxes (see "CSG" below)
│   ├── Outer  (CSGBox3D)         a big solid box...
│   ├── Inner  (CSGBox3D)         ...minus a slightly smaller box = a hollow room
│   ├── PillarA, PillarB, Block   added back inside the room
│   ├── Ring (CSGTorus3D)         glowing ring to fly through
│   └── Panel...                  glowing strips on the walls (help you see where you are)
├── RedLight, BlueLight, WarmLight (OmniLight3D)
├── Ship (CharacterBody3D)        + ship.gd
│   ├── CollisionShape            a sphere: the ship's shape for the physics engine
│   ├── Camera (Camera3D)         cockpit view
│   └── Headlight (SpotLight3D)   lights up where you look
└── HUD (CanvasLayer)             2D overlay
    ├── SpeedLabel, Crosshair, Help (Label)
```

---

## 3. Core concepts

### Why tutorial 01's camera can't do this
The free camera stored two angles, `_yaw` and `_pitch`, and rebuilt its rotation from them every time.
Yaw was always around the **world's** up axis. That works for walking, but:
- there's no roll,
- pitch had to stop at ±89°, because at straight up/down "turn left around world-up" becomes a roll
  (this is called **gimbal lock**),
- upside down, mouse left/right would feel reversed.

A 6DoF ship has no "world up". Every turn is around **the ship's own axes**, from wherever it's
pointing right now. `ship.gd` does exactly that with `rotate_object_local(axis, angle)`:

| Turn | Local axis | In code |
|---|---|---|
| Pitch | the ship's right (+X) | `Vector3.RIGHT` |
| Yaw | the ship's up (+Y) | `Vector3.UP` |
| Roll | the ship's back (+Z) | `Vector3.BACK` |

### The basis: the ship's own three axes
`transform.basis` holds three vectors: where the ship's X (right), Y (up) and Z (back) axes
currently point **in the world**. You can think of it as a 3×3 matrix.
- `transform.basis * local_vector` turns a direction in ship terms ("forward = (0,0,-1)") into a world
  direction. The ship uses this to push itself forward wherever its nose points.
- `-transform.basis.z` is the ship's forward direction, `transform.basis.y` its up.

The code calls `basis.orthonormalized()` every step. Floating-point rounding errors from thousands of small
rotations would otherwise make the axes slowly stop being exactly 90° apart and exactly 1 long.

### Physics bodies: who moves what?
Godot has several kinds of physics bodies. Choosing the right one is one of the first real decisions:

| Node | Who moves it | Used for |
|---|---|---|
| `StaticBody3D` (or CSG with *Use Collision*) | nobody, it doesn't move | walls, floors, the level |
| `CharacterBody3D` | **your code** sets `velocity`, then `move_and_slide()` | players, enemies: precise control |
| `RigidBody3D` | **the physics engine** (you apply forces) | crates, debris, things that tumble |

The ship is a `CharacterBody3D`: we decide exactly how it accelerates and turns, and the engine
only handles "don't go through walls". `motion_mode` is set to **Floating** (Inspector, *Motion Mode*),
which means there is no floor or gravity concept, the right choice for flying.

A physics body needs a **`CollisionShape3D`** child with a shape. The ship uses a sphere (radius 0.6 m).
A sphere looks the same from every direction, so turning can never get the ship stuck in a wall.

### `_physics_process` vs. `_process`
- `_process(delta)` runs once per rendered frame: 30, 60 or 240 times per second, depending on the PC.
- `_physics_process(delta)` runs at a **fixed** 60 times per second, in step with the physics engine.

Anything that moves physics bodies belongs in `_physics_process`. This becomes very important for
multiplayer later: a fixed step makes the simulation predictable.

### Inertia and damping
The ship doesn't set its speed directly. Thrust **adds** to `velocity` (acceleration), and every
step a bit of the velocity is taken away again (damping):

```gdscript
velocity += acceleration * delta
velocity *= exp(-linear_damping * delta)
```

Why `exp()` and not simply `velocity *= 0.98`? Because `0.98` per step means "lose 2% per frame":
at 120 FPS the ship would slow down twice as fast as at 60 FPS. `exp(-damping * delta)` gives the
same result per *second* no matter how big the steps are. You'll see the same trick for smooth
keyboard turning (`lerp(..., 1.0 - exp(-turn_response * delta))`).

`linear_damping = 0` would be pure Newtonian space physics: you drift forever until you thrust the other way.

### Colliding: `move_and_slide()` and the slide fix
`move_and_slide()` moves the ship by `velocity * delta`, stops it at walls, and slides it along them.
Afterwards the code goes through each surface it touched (`get_slide_collision(i)`) and
removes the part of the velocity that points **into** the surface:

```gdscript
velocity = velocity.slide(normal)
```

The **normal** is the direction pointing straight out of a surface. `slide()` keeps only the part of
the vector that runs along the surface. Without this, the velocity would keep pointing into the wall,
the HUD would show a speed while you're stuck, and the ship would stick to the wall after you let go.

### CSG: building levels from boxes
**CSG** (constructive solid geometry) combines simple shapes with *union*, *subtraction* and
*intersection*. The room is one `CSGCombiner3D`:
1. `Outer` box (union): a solid block 42 × 18 × 42 m.
2. `Inner` box (**subtraction**, see *Operation* in the Inspector): cuts out a 40 × 16 × 40 m hole,
   leaving 1 m thick walls.
3. Pillars, ring and panels (union): added back.

**Order matters**: children are applied top to bottom. A pillar placed *above* `Inner` in the tree would
be cut away again. *Use Collision* on `Level` gives the whole thing a collision shape automatically.

CSG is perfect for blocking out levels and prototypes. Real game levels are usually modeled in a
3D program later (tutorial 04), but for tunnels CSG gets us very far.

### Referencing other nodes: `@export var speed_label: Label`
The ship needs to write to a label in the HUD. Instead of hard-coding a path in the script, it
exports a variable of type `Label`. Select `Ship` and look at the Inspector under *HUD*: the
field points at `SpeedLabel`. You can drag any Label onto it. This is like dependency injection:
the script says what it needs, the scene supplies it.

### 2D on top of 3D: `CanvasLayer` and anchors
A `CanvasLayer` draws its children (UI `Control` nodes like `Label`) on top of the 3D view, unaffected
by the camera. **Anchors** pin a control to a part of the screen: `Crosshair` is anchored to the
center, `Help` to the bottom left. They stay in place when the window is resized.
Click `Crosshair` and look at the anchor toolbar above the viewport (it switches to 2D view).

---

## 4. Things to look at

1. Read `scripts/ship.gd` from top to bottom. It's about 120 lines with comments.
2. Select `Ship` and change values under *Movement* and *Rotation* in the Inspector, then run again.
   Better: run the game, switch the Scene dock to **Remote**, select `Ship` there and change values
   **while flying**.
3. Select `Inner` in the tree and change *Operation* to *Union* and back. Watch the room.
4. Debug > **Visible Collision Shapes** (menu at the top), then run: you'll see the ship's sphere
   and the level's collision mesh drawn as wireframes.

---

## 5. Exercises

Try first, ask me for hints if you're stuck. Tell me when you're done and I'll review with `git diff`.

**Exercise 1: Tune the feel** *(easy, Inspector only)*
Find settings you like. Then try these two extremes and describe how they feel:
- Space sim: `linear_damping = 0`, `thrust = 8`.
- Arcade: `linear_damping = 5`, `thrust = 80`.

**Exercise 2: Headlight switch** *(easy, code)*
Add an input action `toggle_light` (key **F**) and switch the headlight on and off with it.
*Hint: the ship can reach its child with `$Headlight`. A light has a `visible` property.*

**Exercise 3: Bounce instead of slide** *(medium)*
Make the ship bounce off walls like a ball, losing some speed each time.
Add an `@export var bounciness: float = 0.5` so you can tune it.
*Hint: the slide fix already loops over every surface you hit. Look up `Vector3.bounce()` in the
docs (Help > Search Help, or Ctrl-click on `slide` in the script editor).*

**Exercise 4: Afterburner energy** *(medium)*
Boost should use up energy: it drains while Shift is held and recharges slowly when it isn't.
With no energy left, boost doesn't work. Show the energy in the HUD with a second label.
*Hint: you need one more variable that changes every step, and `clamp()`. For the label, do the same
as `speed_label`. Bonus: use a `ProgressBar` instead of a Label.*

**Exercise 5: A tunnel to a second room** *(medium, editor only)*
Use CSG to build a tunnel from the back wall into a second, smaller room.
*Hint: a new solid box and a new subtracted box, like `Outer`/`Inner`, then a subtracted box that
connects the two rooms. Think about the order of the children (see "CSG" above). Put a light
in the new room.*

This tunnel is a first taste of tutorial 04.

---

## Files

```
02_6dof_flight/
├── project.godot   project settings, input map
├── main.tscn       room, lights, ship, HUD
├── scripts/
│   └── ship.gd     6DoF flight with inertia and collisions
└── README.md       this file
```
