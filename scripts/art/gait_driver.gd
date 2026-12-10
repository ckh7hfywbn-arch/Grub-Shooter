class_name GaitDriver
extends Node
## Keeps a model's walk/run in step with how fast it actually moves, for
## models whose clips are picked by someone else (the story's cutscenes play
## "walk" or "run" on the kid and move him with a tween). Only the playback
## rate changes; the clip is never switched here.

var model_name := ""
var model: Node3D
var ap: AnimationPlayer
var _last := Vector3.INF
var _speed := 0.0
var _touched := false


static func attach(m: Node3D, name_: String) -> GaitDriver:
	if m == null:
		return null
	var ap_: AnimationPlayer = m.get_meta("ap") if m.has_meta("ap") else ModelLoader.find_player(m)
	if ap_ == null:
		return null
	var d := GaitDriver.new()
	d.name = "GaitDriver"
	d.model_name = name_
	d.model = m
	d.ap = ap_
	m.add_child(d)
	return d


func _process(dt: float) -> void:
	if ap == null or not is_instance_valid(ap) or not model.is_visible_in_tree():
		_last = Vector3.INF
		return
	var p := model.global_position
	if _last != Vector3.INF and dt > 0.0:
		var v := Vector2(p.x - _last.x, p.z - _last.z).length() / dt
		if v < 20.0:          # faster than that is a teleport, not a step
			_speed = lerpf(_speed, v, minf(dt * 10.0, 1.0))
	_last = p
	var clip := String(ap.current_animation)
	if clip in Gait.loop_names() and Gait.design_speed(model_name, clip) > 0.0 and _speed > 0.2:
		ap.speed_scale = Gait.rate(model_name, clip, _speed, model, 0.0, 0.6, 1.8)
		_touched = true
	elif _touched:
		ap.speed_scale = 1.0
		_touched = false
