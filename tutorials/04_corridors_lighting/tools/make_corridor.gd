extends SceneTree
## Generates assets/corridor.gltf: one straight tunnel segment, 10 m long.
##
## You do NOT need to read or run this to do the tutorial. In a real project this model would
## come from a 3D program such as Blender ("File > Export > glTF 2.0"). This script plays the
## part of Blender, so the repo needs no external tools. Run it again only if you change it:
##
##   Godot_v4.7.2-stable_win64_console.exe --headless --path tutorials/04_corridors_lighting -s res://tools/make_corridor.gd
##
## What it builds (all sizes in meters, the tunnel runs along the Z axis, centered at 0):
##   "Tunnel-col"  an octagonal shell (inner width 5, walls 0.5 thick) with a rib in the middle.
##                 The "-col" at the end of the name tells Godot's importer: "also generate a
##                 static collision body from this mesh". See the README, "Imported assets".
##   "LightStrips" two thin glowing strips under the ceiling. No "-col": nothing collides with them.
##
## Surfaces use three materials named TunnelWall, TunnelRib and LightStrip. The importer maps
## them to our own .tres materials (see assets/corridor.gltf.import).

const LENGTH := 10.0
const INNER := 2.5        # apothem (center to the middle of a flat side) of the inside
const OUTER := 3.0        # apothem of the outside: walls are 0.5 m thick
const RIB_INNER := 2.2    # the rib sticks 0.3 m into the tunnel
const RIB_HALF := 0.25    # the rib is 0.5 m wide
const STRIP_HALF_W := 0.2
const STRIP_DEPTH := 0.1


func _init() -> void:
	var root := Node3D.new()
	root.name = "Corridor"

	var tunnel := MeshInstance3D.new()
	tunnel.name = "Tunnel-col"
	var mesh := ArrayMesh.new()
	_add_surface(mesh, _shell(), _material("TunnelWall", Color(0.4, 0.41, 0.44), 0.4, 0.6))
	_add_surface(mesh, _rib(), _material("TunnelRib", Color(0.25, 0.24, 0.23), 0.7, 0.4))
	tunnel.mesh = mesh
	root.add_child(tunnel)
	tunnel.owner = root

	var strips := MeshInstance3D.new()
	strips.name = "LightStrips"
	var strip_mesh := ArrayMesh.new()
	var light := _material("LightStrip", Color(0.7, 0.9, 1.0), 0.0, 0.5)
	light.emission_enabled = true
	light.emission = Color(0.7, 0.9, 1.0)
	_add_surface(strip_mesh, _strips(), light)
	strips.mesh = strip_mesh
	strips.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(strips)
	strips.owner = root

	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_scene(root, state)
	if err == OK:
		err = doc.write_to_filesystem(state, "res://assets/corridor.gltf")
	print("make_corridor: ", "wrote res://assets/corridor.gltf" if err == OK else "error %d" % err)
	root.free()
	quit()


func _material(mat_name: String, color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.resource_name = mat_name
	mat.albedo_color = color
	mat.metallic = metallic
	mat.roughness = roughness
	return mat


func _add_surface(mesh: ArrayMesh, st: SurfaceTool, mat: Material) -> void:
	st.generate_tangents()
	st.commit(mesh)
	mesh.surface_set_material(mesh.get_surface_count() - 1, mat)


## Corner k of an octagon with the given apothem. The corners sit at 22.5° + k * 45°,
## so the flat sides face right, up, left and down (a flat floor and ceiling).
func _corner(k: int, apothem: float) -> Vector2:
	var angle := deg_to_rad(22.5 + 45.0 * k)
	var radius := apothem / cos(deg_to_rad(22.5))
	return Vector2(cos(angle), sin(angle)) * radius


func _shell() -> SurfaceTool:
	var st := _begin()
	var z0 := -LENGTH / 2.0
	var z1 := LENGTH / 2.0
	for k in 8:
		var i0 := _corner(k, INNER)
		var i1 := _corner(k + 1, INNER)
		var o0 := _corner(k, OUTER)
		var o1 := _corner(k + 1, OUTER)
		var side_normal := Vector3(cos(deg_to_rad(45.0 * (k + 1))), sin(deg_to_rad(45.0 * (k + 1))), 0.0)
		var u0 := k * 0.5
		var u1 := (k + 1) * 0.5
		# inside: the normal points to the tunnel's center
		_quad(st, _v(i0, z0), _v(i1, z0), _v(i1, z1), _v(i0, z1), -side_normal, u0, u1, z0, z1)
		# outside
		_quad(st, _v(o0, z0), _v(o1, z0), _v(o1, z1), _v(o0, z1), side_normal, u0, u1, z0, z1)
		# end rings at both ends
		_quad(st, _v(i0, z0), _v(i1, z0), _v(o1, z0), _v(o0, z0), Vector3.FORWARD, u0, u1, 0.0, 0.25)
		_quad(st, _v(i0, z1), _v(i1, z1), _v(o1, z1), _v(o0, z1), Vector3.BACK, u0, u1, 0.0, 0.25)
	return st


func _rib() -> SurfaceTool:
	var st := _begin()
	var z0 := -RIB_HALF
	var z1 := RIB_HALF
	for k in 8:
		var r0 := _corner(k, RIB_INNER)
		var r1 := _corner(k + 1, RIB_INNER)
		var w0 := _corner(k, INNER)
		var w1 := _corner(k + 1, INNER)
		var side_normal := Vector3(cos(deg_to_rad(45.0 * (k + 1))), sin(deg_to_rad(45.0 * (k + 1))), 0.0)
		var u0 := k * 0.5
		var u1 := (k + 1) * 0.5
		_quad(st, _v(r0, z0), _v(r1, z0), _v(r1, z1), _v(r0, z1), -side_normal, u0, u1, z0, z1)
		_quad(st, _v(r0, z0), _v(r1, z0), _v(w1, z0), _v(w0, z0), Vector3.FORWARD, u0, u1, 0.0, 0.1)
		_quad(st, _v(r0, z1), _v(r1, z1), _v(w1, z1), _v(w0, z1), Vector3.BACK, u0, u1, 0.0, 0.1)
	return st


func _strips() -> SurfaceTool:
	var st := _begin()
	var y_top := INNER
	var y_bot := INNER - STRIP_DEPTH
	var x0 := -STRIP_HALF_W
	var x1 := STRIP_HALF_W
	for span: Vector2 in [Vector2(-4.8, -0.5), Vector2(0.5, 4.8)]:
		var z0 := span.x
		var z1 := span.y
		_quad(st, Vector3(x0, y_bot, z0), Vector3(x1, y_bot, z0), Vector3(x1, y_bot, z1), Vector3(x0, y_bot, z1), Vector3.DOWN, 0, 1, 0, 1)
		_quad(st, Vector3(x0, y_bot, z0), Vector3(x0, y_top, z0), Vector3(x0, y_top, z1), Vector3(x0, y_bot, z1), Vector3.LEFT, 0, 1, 0, 1)
		_quad(st, Vector3(x1, y_bot, z0), Vector3(x1, y_top, z0), Vector3(x1, y_top, z1), Vector3(x1, y_bot, z1), Vector3.RIGHT, 0, 1, 0, 1)
		_quad(st, Vector3(x0, y_bot, z0), Vector3(x1, y_bot, z0), Vector3(x1, y_top, z0), Vector3(x0, y_top, z0), Vector3.FORWARD, 0, 1, 0, 1)
		_quad(st, Vector3(x0, y_bot, z1), Vector3(x1, y_bot, z1), Vector3(x1, y_top, z1), Vector3(x0, y_top, z1), Vector3.BACK, 0, 1, 0, 1)
	return st


func _begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


func _v(p: Vector2, z: float) -> Vector3:
	return Vector3(p.x, p.y, z)


## Adds the quad a-b-c-d as two triangles, facing `normal`. Godot draws a triangle's front side
## when its corners appear clockwise, so the corner order is flipped if needed.
func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3,
		u0: float, u1: float, v0: float, v1: float) -> void:
	var uv_a := Vector2(u0, v0)
	var uv_b := Vector2(u1, v0)
	var uv_c := Vector2(u1, v1)
	var uv_d := Vector2(u0, v1)
	if (b - a).cross(c - a).dot(normal) > 0.0:
		# counter-clockwise seen from the front: reverse the order
		var t := b; b = d; d = t
		var tuv := uv_b; uv_b = uv_d; uv_d = tuv
	for pair: Array in [[a, uv_a], [b, uv_b], [c, uv_c], [a, uv_a], [c, uv_c], [d, uv_d]]:
		st.set_normal(normal)
		st.set_uv(pair[1])
		st.add_vertex(pair[0])
