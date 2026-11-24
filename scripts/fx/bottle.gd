class_name Bottle
extends Node3D
## Chai rượu ném ra từ Bình Lắc: bay theo đường cong rồi vỡ tại điểm đích.

signal landed(pos: Vector3)

var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _t := 0.0
var _dur := 0.45
var _height := 2.0
var _mesh: MeshInstance3D


static func throw(parent: Node, from: Vector3, to: Vector3, level: int) -> Bottle:
	var b := Bottle.new()
	b._from = from
	b._to = to
	b._dur = 0.38 + 0.06 * level
	b._height = 1.6 + 0.4 * level
	parent.add_child(b)
	b.global_position = from
	return b


func _ready() -> void:
	_mesh = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.05
	cm.bottom_radius = 0.11
	cm.height = 0.3
	_mesh.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.6, 0.3, 0.8)
	m.emission_enabled = true
	m.emission = Color(0.8, 0.4, 1.0)
	m.emission_energy_multiplier = 2.5
	m.metallic = 0.3
	m.roughness = 0.2
	_mesh.material_override = m
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(_mesh)
	var l := OmniLight3D.new()
	l.light_color = Color(0.8, 0.45, 1.0)
	l.light_energy = 1.2
	l.omni_range = 2.0
	add_child(l)


func _process(delta: float) -> void:
	_t += delta / _dur
	var k := minf(_t, 1.0)
	var p := _from.lerp(_to, k)
	p.y = lerpf(_from.y, _to.y, k) + sin(k * PI) * _height
	global_position = p
	_mesh.rotation.z += delta * 14.0
	_mesh.rotation.x += delta * 9.0
	if _t >= 1.0:
		FX.sparks(get_parent(), _to + Vector3.UP * 0.3, Color(0.85, 0.5, 1.0), 26, 4.0, 0.45)
		FX.sparks(get_parent(), _to + Vector3.UP * 0.2, Color(0.9, 0.95, 1.0), 10, 6.0, 0.25)
		landed.emit(_to)
		queue_free()
