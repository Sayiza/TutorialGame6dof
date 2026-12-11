# Tutorial 03: Shooting & Collisions

The room and the ship from tutorial 02, now with a gun and six floating targets. Shoot them all.
On the way you'll learn how scenes are reused as **blueprints** (instancing), how game objects
talk to each other without knowing each other (**signals**), and how the physics engine decides
**who can hit what** (collision layers and masks).

---

## 1. How to open and run it

1. Start Godot, click **Import**, choose `C:\Work\Game001\tutorials\03_shooting\project.godot`.
2. Press **F5**.

| Input | Action |
|---|---|
| **Left mouse** | Fire (hold for automatic fire) |
| **Mouse** | Pitch and yaw |
| **Q / E** | Roll left / right |
| **Arrow keys** | Pitch and yaw by keyboard |
| **W / S, A / D** | Thrust forward / back, strafe left / right |
| **Space / Ctrl or C** | Strafe up / down |
| **Shift** | Boost |
| **F** | Headlight on/off |
| **Tab** | Free / capture the mouse |
| **Esc** | Quit |

Things to try: shoot the target right in front of you. Watch the score in the top right. Shoot a
wall and see the bullet disappear. Boost forward while firing and notice that the bullets still
fly away from you (they inherit the ship's speed).

---

## 2. The scene tree

This tutorial has **three** scenes instead of one:

```
main.tscn
Main (Node3D)                        + main.gd: score, "all targets destroyed"
├── WorldEnvironment
├── Level (CSGCombiner3D)            the room from tutorial 02 (walls now 2 m thick)
├── RedLight, BlueLight, WarmLight
├── Targets (Node3D)                 just a folder for the targets
│   ├── Target1 ... Target6          six INSTANCES of target.tscn (note the film icon)
├── Projectiles (Node3D)             empty at start; bullets are added here while you fire
├── Ship (CharacterBody3D)           + ship.gd
│   ├── CollisionShape, Camera, Headlight
│   └── Muzzle (Marker3D)            where bullets start
└── HUD (CanvasLayer)
    └── SpeedLabel, ScoreLabel, Crosshair, MessageLabel, Help

target.tscn
Target (StaticBody3D)                + target.gd, in group "targets"
├── CollisionShape                   sphere, radius 0.9
└── Model (Node3D)                   spins; holds the visible meshes
    ├── Core (MeshInstance3D)
    └── Ring (MeshInstance3D)

bullet.tscn
Bullet (Node3D)                      + bullet.gd
├── Mesh (MeshInstance3D)            small glowing ball
├── Glow (OmniLight3D)               the bullet lights up the walls as it flies
└── Lifetime (Timer)                 deletes the bullet after 2 s
```

---

## 3. Core concepts

### Scenes are blueprints: instancing
Any scene can be used inside another scene. `target.tscn` is designed once; `main.tscn` contains
six **instances** of it. Java analogy: the `.tscn` file is the **class**, each instance is an **object**.

- Open `target.tscn`, change the core's color, save: **all six** targets change.
- Select `Target6` in `main.tscn`: in the Inspector, `Points` is 25 and `Spin Speed` is 3, with a
  little "revert" arrow next to them. Those are **per-instance overrides**: this one target differs
  from the blueprint, the others use its defaults.
- To place another target: drag `target.tscn` from the FileSystem dock into the viewport or onto
  the `Targets` node.

Instances can also be created **while the game runs**. That's how bullets work. In `ship.gd`:

```gdscript
@export var bullet_scene: PackedScene      # set to bullet.tscn in the Inspector

var bullet := bullet_scene.instantiate() as Bullet   # 1. build a new copy (like "new Bullet()")
bullet_parent.add_child(bullet)                      # 2. put it into the tree: now it exists in the game
bullet.global_transform = $Muzzle.global_transform   # 3. place it at the muzzle
bullet.velocity = -global_transform.basis.z * bullet_speed + velocity   # 4. send it off
```

Things to notice:
- A node only takes part in the game (gets drawn, gets `_physics_process` calls) once it is **in the tree**.
  `instantiate()` alone builds it in memory, nothing more.
- Bullets go under `Projectiles`, **not under the ship**. A child moves with its parent: bullets
  attached to the ship would swing around with every turn you make.
- `global_transform` is the position/rotation in world space, independent of the parent.
  `transform` (without "global") is relative to the parent.
- Removing a node: `queue_free()`. It deletes the node at the end of the current frame, which is
  safe even if other code still uses it during this frame. There's no garbage collector for nodes:
  a bullet that is never freed lives forever (that's why every bullet has a `Lifetime`).

### `class_name` and `is`
`bullet.gd` starts with `class_name Bullet`, `target.gd` with `class_name Target`. That registers
them as **global types**, usable anywhere:
- as a type: `var bullet: Bullet`, `as Bullet`
- in type checks: `if collider is Target:` (like `instanceof` in Java)

Without `class_name`, a script is anonymous and you could only check `has_method("hit")`.

### Signals
A **signal** is an event a node announces; other nodes **connect** a function to it, and that
function is called each time the signal is **emitted**. Java analogy: the Observer pattern / event
listeners, with the listener list built into every node.

This project uses signals in three ways:

**1. A built-in signal, connected in the editor.** A `Timer` emits `timeout` when it runs out.
Open `bullet.tscn`, select `Lifetime`, and open the **Node** tab (next to the Inspector):
`timeout` is connected to `queue_free()` on `Bullet`. No code needed. (The green icon next to a
function in the script editor also shows that a signal is connected to it.)

**2. Your own signal.** `target.gd` declares and emits one:
```gdscript
signal destroyed(points: int)
...
destroyed.emit(points)
```

**3. Connecting in code.** `main.gd` connects to every target when the game starts:
```gdscript
for target: Target in get_tree().get_nodes_in_group("targets"):
    target.destroyed.connect(_on_target_destroyed)
```
`_on_target_destroyed` without `()` is the function itself (like a method reference
`this::onTargetDestroyed` in Java), not a call. When a target emits `destroyed(25)`,
`_on_target_destroyed(25)` runs.

**Why signals and not a direct call?** The target doesn't know whether anyone keeps a score,
and it doesn't need to. You could drop targets into a level with no score at all, or have a
sound player *and* the score both listen. A common Godot rule of thumb:
**call down, signal up**. A parent may call methods on its children directly (it owns them);
a child tells its parent (or anyone) about events with signals.
(The ship writing to `SpeedLabel` via an `@export` reference is the "call" style; fine for a
quick HUD, but the score uses the cleaner signal style.)

### Groups
A **group** is a tag on nodes. `target.tscn`'s root is in the group `targets` (Node tab >
**Groups**), so every instance is too. `get_tree().get_nodes_in_group("targets")` returns all of
them, however many you place. Handy for "all enemies", "all pickups", "everything that can be damaged".

A detail: a parent's `_ready()` runs **after** the `_ready()` of all its children. That's why
`Main` can find all the targets in its `_ready()`: they already exist.

### Collision layers and masks
Every physics object has two sets of 32 checkboxes:
- **Layer**: what *I am*.
- **Mask**: what *I look for* (what I collide with or detect).

Object A collides with B if B's layer is in A's mask. The layers have names in this project
(Project Settings > General > **Layer Names > 3D Physics**):

| Layer | Name | Who is on it | Mask (what it hits) |
|---|---|---|---|
| 1 | world | the `Level` (CSG) | (doesn't move, needs no mask) |
| 2 | player | `Ship` | world + targets |
| 3 | targets | every `Target` | nothing (it never moves) |
| 4 | pickups | nothing yet (exercise 4) | |

The bullet isn't a physics object, but its ray uses a mask too: **world + targets**. Not
player: so you can't shoot yourself, even though bullets start *inside* the ship.

Select `Ship` and look at **Collision** in the Inspector: hover the checkboxes to see the names.
In the code, a mask is a number with one bit per layer: layer 1 = 1, layer 2 = 2, layer 3 = 4,
layer 4 = 8. "world + targets" = 1 + 4 = **5**. `@export_flags_3d_physics` in `bullet.gd` shows such
a number as named checkboxes in the Inspector.

### Why the bullet uses a ray (tunneling)
The obvious way to build a bullet is an `Area3D` (an invisible shape that **reports** overlaps with
a `body_entered` signal) moved forward each step. That works for slow things, but bullets are fast:

- The bullet flies 40 m/s plus the ship's speed (up to 36 m/s boosting) = **76 m/s**.
- At 60 physics steps per second that is **1.27 m per step**. The bullet doesn't fly, it *jumps*.
- The CSG walls are only **surfaces** for the physics engine (a mesh of triangles), not solid blocks.
  If the surface lies between two jumps, the bullet never overlaps it and flies straight through.

This is called **tunneling**. When this tutorial was built, an `Area3D` bullet at 80 m/s went
through the back wall 45 times out of 46.

So the bullet asks a different question each step: *"if I fly in a straight line from here to
where I'll be next step, what do I hit first?"* That's a **ray cast**:

```gdscript
var query := PhysicsRayQueryParameters3D.create(from, to, collision_mask)
var hit := get_world_3d().direct_space_state.intersect_ray(query)
```

A ray checks the whole path, so nothing can be skipped, at any speed. The result tells you
what was hit (`hit["collider"]`), exactly where (`hit["position"]`) and the surface direction
there (`hit["normal"]`). Shooters use this for nearly every fast projectile; really fast weapons
("hitscan", like a laser) are just one long ray in a single step.

`Area3D` is still the right tool for things that are slow or stand still: pickups, trigger
zones ("player entered the tunnel"), damage fields. You'll build one in exercise 4.

One more detail: the `Muzzle` sits *inside* the ship's collision sphere. Since the ship can never
be inside a wall, the ray always starts in open space. With the muzzle further forward, bullets
fired while pressed against a wall started behind the wall surface and flew through.

---

## 4. Things to look at

1. Read the four scripts in `scripts/`: `ship.gd` (only `_shoot()` is new), `bullet.gd`,
   `target.gd`, `main.gd`.
2. Run the game, switch the Scene dock to **Remote** and open `Projectiles` while you fire: bullets
   appear and disappear. Each is gone after hitting something or after 2 seconds.
3. In `bullet.tscn` select `Lifetime`, open the **Node** tab, look at the connected signal. Then
   look at the long list of other signals nodes offer (select `Ship`, for example).
4. Select `Ship` and set `Bullet Parent` (Inspector > *Weapons*) to `Ship` itself. Run, fire, turn.
   What happens to the bullets? Set it back to `Projectiles`.
5. Select `Ship` and turn off its **Mask** checkbox for layer 3 (targets). Fly into a target. Turn it back on.

---

## 5. Exercises

Try first, ask me for hints if you're stuck. Tell me when you're done and I'll review with `git diff`.

**Exercise 1: Twin guns** *(easy)*
Add a second muzzle so the ship fires alternately from the left and from the right.
*Hint: two `Marker3D` children instead of one (inside the ship's sphere, e.g. x = ±0.3). One `bool`
that flips every shot picks the muzzle.*

**Exercise 2: Tougher targets** *(easy)*
Targets should take 3 hits. Give each hit visible feedback, e.g. the model briefly grows.
`Target6` should need 5 hits.
*Hint: an `@export var health`. Emit `destroyed` only when it reaches 0. For the feedback, look up
`create_tween()` and `tween_property()`: a tween animates a property over time, e.g. `Model`'s `scale`.*

**Exercise 3: Explosions** *(medium, instancing)*
When a target is destroyed, show an explosion: a new scene `explosion.tscn` with a short flash of
light and/or particles, that removes itself when done.
*Hint: `GPUParticles3D` with `One Shot` and `Emitting` on, and a mesh in its draw pass. Its `finished`
signal is perfect for `queue_free`. Who should create the explosion? Not as a child of the target
(why not?). Instance it like the ship instances bullets.*

**Exercise 4: Ammo and an ammo pickup** *(medium, Area3D)*
The ship starts with 30 bullets and can't fire with 0; show the ammo in the HUD. Place a pickup
(new scene: an `Area3D` with a shape and a mesh) that refills the ammo when you fly through it,
then disappears.
*Hint: put the pickup on layer 4 "pickups" with mask "player". An `Area3D` emits `body_entered(body)`
when a body enters it: connect it in the editor (Node tab, double-click the signal). Check that the
body is really the ship (`class_name` again).*

**Exercise 5: Play again** *(easy)*
When all targets are destroyed, show "Press R to play again" and restart the level on **R**.
*Hint: a new input action `restart`. `get_tree().reload_current_scene()`. Should R also work in the
middle of a game? Your choice.*

---

## Files

```
03_shooting/
├── project.godot      project settings, input map, collision layer names
├── main.tscn          room, lights, targets, ship, HUD
├── target.tscn        one target (instanced six times in main.tscn)
├── bullet.tscn        one bullet (instanced by the ship while firing)
├── scripts/
│   ├── main.gd        score and win message, connects to the targets' signals
│   ├── ship.gd        6DoF flight from tutorial 02 + shooting
│   ├── bullet.gd      flies and hits things with a ray cast
│   └── target.gd      announces its destruction with a signal
└── README.md          this file
```
