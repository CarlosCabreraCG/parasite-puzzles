class_name ScientistFigure
extends Node3D
## Modelo articulado del científico, mirando a +Z. Lo usan el cuerpo poseído y el falso científico.
## Solo adopta posturas: quien lo usa decide cuál y cuándo.

const MODEL := preload("res://assets/models/scientist.glb")
const SIDES: Array[String] = ["L", "R"]
## El faldón de la bata acompaña al muslo solo en parte.
const TAIL_FOLLOW := 0.6

var _model := MODEL.instantiate() as Node3D
var _body := _model.get_node("Body") as Node3D
var _head := _model.get_node("Body/Head") as Node3D
var _infection := _model.get_node("Body/Infection") as Node3D


func _init() -> void:
	add_child(_model)


## `phase` en radianes (2 PI = dos zancadas). `effort` va de 0, quieto, a 1, carrera.
func pose_run(phase: float, effort: float) -> void:
	_model.position.y = absf(cos(phase)) * 0.05 * effort
	_body.rotation = Vector3(0.16, sin(phase) * 0.12, 0.0) * effort
	_head.rotation = Vector3(-0.1, sin(phase) * -0.1, 0.0) * effort
	for i in SIDES.size():
		var swing := phase + PI * i
		# La rodilla se dobla mientras el muslo avanza.
		_set_leg(SIDES[i], (-0.15 - sin(swing) * 0.7) * effort, (0.25 + maxf(cos(swing), 0.0)) * effort)
		_set_arm(SIDES[i], Vector3(sin(swing) * 0.65 * effort, 0, 0), lerpf(-0.15, -1.4, effort))


## De pie y algo torcido, como quien aún no sabe llevar el cuerpo.
func pose_possessed(time: float) -> void:
	var breath := sin(time * 1.7)
	# Tirón breve de la cabeza cada pocos segundos.
	var twitch := pow(maxf(sin(time * 1.3), 0.0), 24.0)
	_model.position.y = 0.0
	_body.rotation = Vector3(0.1 + breath * 0.012, 0.0, sin(time * 0.6) * 0.03)
	_head.rotation = Vector3(0.18, twitch * 0.5, -0.24 + sin(time * 0.45) * 0.06 + twitch * 0.3)
	_set_leg("L", -0.06, 0.08)
	_set_leg("R", 0.02, 0.05)
	_set_arm("L", Vector3(-0.08 + breath * 0.02, 0.0, -0.05), -0.12)
	_set_arm("R", Vector3(-0.12, 0.0, 0.2 + breath * 0.02), -0.6 - twitch * 0.4)


## Aspecto del subconsciente: velo de luz y sin rastro del parásito.
func make_spectral(tint: Color) -> void:
	_infection.visible = false
	var veil := StandardMaterial3D.new()
	veil.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	veil.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	veil.albedo_color = tint
	for part: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		part.material_overlay = veil


func _set_leg(side: String, thigh: float, knee: float) -> void:
	(_model.get_node("Thigh" + side) as Node3D).rotation.x = thigh
	(_model.get_node("Tail" + side) as Node3D).rotation.x = thigh * TAIL_FOLLOW
	(_model.get_node("Thigh%s/Shin%s" % [side, side]) as Node3D).rotation.x = knee


func _set_arm(side: String, shoulder: Vector3, elbow: float) -> void:
	(_body.get_node("Arm" + side) as Node3D).rotation = shoulder
	(_body.get_node("Arm%s/Forearm%s" % [side, side]) as Node3D).rotation.x = elbow
