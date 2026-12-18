@tool
class_name BevelBoxMesh
extends ArrayMesh
## A box with chamfered edges, so props catch a highlight along their edges instead of
## ending in razor-sharp corners. Drop-in for BoxMesh in hand-written scenes:
##   [sub_resource type="ArrayMesh" id="x"]  script = ExtResource("bevel"), size = ..., bevel = ...
## Materials in materials/ are triplanar, so no UVs are needed (simple box UVs are added anyway).

@export var size := Vector3.ONE:
	set(v):
		size = v
		_rebuild()
@export var bevel := 0.01:
	set(v):
		bevel = v
		_rebuild()
@export var material: Material:
	set(v):
		material = v
		_rebuild()


func _init() -> void:
	_rebuild.call_deferred()


func _rebuild() -> void:
	clear_surfaces()
	var h := size / 2.0
	var b := clampf(bevel, 0.0, minf(h.x, minf(h.y, h.z)) * 0.99)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Every face of a chamfered box is the hull of corner points with some coordinates pulled in
	# by b. Build each face from the 24 "inset" vertices: for corner signs s, vertex v(s, axis)
	# sits at the corner pulled in along the two axes other than `axis`.
	var inner := h - Vector3(b, b, b)
	# 6 main faces
	for axis in 3:
		for sgn: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = sgn
			var u := (axis + 1) % 3
			var w := (axis + 2) % 3
			var quad: Array[Vector3] = []
			for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var p := Vector3.ZERO
				p[axis] = sgn * h[axis]
				p[u] = c.x * inner[u]
				p[w] = c.y * inner[w]
				quad.append(p)
			_quad(st, quad, n)
	# 12 edge chamfers: along axis a, at signs (su, sw) of the two other axes
	for a in 3:
		var u := (a + 1) % 3
		var w := (a + 2) % 3
		for su: float in [-1.0, 1.0]:
			for sw: float in [-1.0, 1.0]:
				var quad: Array[Vector3] = []
				for t: float in [-1.0, 1.0]:
					var p1 := Vector3.ZERO
					p1[a] = t * inner[a]
					p1[u] = su * h[u]
					p1[w] = sw * inner[w]
					var p2 := Vector3.ZERO
					p2[a] = t * inner[a]
					p2[u] = su * inner[u]
					p2[w] = sw * h[w]
					quad.append(p1)
					quad.append(p2)
				var n := Vector3.ZERO
				n[u] = su
				n[w] = sw
				_quad(st, [quad[0], quad[1], quad[3], quad[2]], n.normalized())
	# 8 corner triangles
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var s := Vector3(sx, sy, sz)
				var tri: Array[Vector3] = [
					Vector3(s.x * h.x, s.y * inner.y, s.z * inner.z),
					Vector3(s.x * inner.x, s.y * h.y, s.z * inner.z),
					Vector3(s.x * inner.x, s.y * inner.y, s.z * h.z),
				]
				_tri(st, tri, s.normalized())
	st.generate_tangents()
	st.commit(self)
	if material and get_surface_count() > 0:
		surface_set_material(0, material)


static func _uv(p: Vector3, n: Vector3) -> Vector2:
	var a := n.abs()
	if a.x >= a.y and a.x >= a.z:
		return Vector2(p.z, -p.y)
	if a.y >= a.z:
		return Vector2(p.x, p.z)
	return Vector2(p.x, -p.y)


## Add a polygon, flipping it if needed so it faces along n (Godot front faces are clockwise).
static func _tri(st: SurfaceTool, pts: Array[Vector3], n: Vector3) -> void:
	var face_n := (pts[1] - pts[0]).cross(pts[2] - pts[0])
	var order := [0, 1, 2] if face_n.dot(n) < 0.0 else [0, 2, 1]
	for i: int in order:
		st.set_normal(n)
		st.set_uv(_uv(pts[i], n))
		st.add_vertex(pts[i])


static func _quad(st: SurfaceTool, q: Array[Vector3], n: Vector3) -> void:
	_tri(st, [q[0], q[1], q[2]], n)
	_tri(st, [q[0], q[2], q[3]], n)
