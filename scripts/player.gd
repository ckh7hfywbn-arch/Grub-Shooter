class_name Player
extends CharacterBody3D
## First-person player with Guppy loaded in his blaster.

signal died

const SPEED := 5.5
const JUMP := 5.4
const GRAVITY := 16.0
const LOOK_SENS := 0.0042
const MOUSE_SCALE := 0.55
const SPRINT := 1.45
const GUPPY_RETURN := 0.6

var main: Node
var touch: TouchControls
var health := 100.0
var power := 0.0
var alive := true
var yaw := 0.0
var pitch := 0.0
var pc_mode := false
var frozen := false   # cutscenes, menus and dialogue
var armed := true     # false until Ryder hands over the blaster
var holster_locked := false   # Guppy on your shoulder, no blaster to draw yet
var burst_unlocked := true   # unlocked at 50% Grub Bond
var grub: Dictionary = GrubData.fresh()["guppy"]   # the loaded Grub's saved data
var trim_color := GrubModel.GUPPY_PURPLE
var burst_hold := false      # meter can fill but the Burst can't fire yet
var sens_mult := 1.0
var mods: Array = []            # equipped blaster mods (story pushes these from the pack)
var weapon_equipped := true     # primary slot holds the blaster (pack's equipment screen)

var head: Node3D
var cam: Camera3D
var viewmodel: Node3D
var muzzle: Node3D
var chamber_guppy: GuppyRig
var shoulder_guppy: GuppyRig
const _SHOULDER_BASE := Vector3(0.4, -0.33, -0.56)
var _shoulder: Node3D
var _shoulder_mat: ShaderMaterial
var drawn := true     # blaster out (H toggles)
## Third person (V toggles): an over-the-shoulder camera and your animated body.
var third_person := false
var crouching := false        # C or Ctrl held
var body: Node3D              # the rigged player model (PlayerModel)
var _body_ap: AnimationPlayer
var _body_anim := ""
var _body_speed := 1.0
var _oneshot_t := 0.0
var _air_t := 0.0
var _tp_blaster: Node3D
var _tp_muzzle: Node3D
var _tp_chamber: GuppyRig
var _tp_shoulder: GuppyRig
var _tp_cam_off := Vector3.ZERO
var _tp_fill: OmniLight3D
var _body_sk: Skeleton3D
var _aim_bones: Array[int] = []
var _aim_bend := 0.0
var _look := PlayerLook.defaults()
const TP_OFFSET := Vector3(0.62, 0.16, 2.3)   # camera over the right shoulder
const TP_CLOSE := 0.85      # closer than this behind the shoulder: hide your body so it never blocks the aim
var _tp_probe := SphereShape3D.new()
var _tp_close := false
const EYE_STAND := 1.62
const EYE_CROUCH := 1.15
var carried: Prop
var _throw_cd := 0.0
# Obsidian Burst wind-up
const CHARGE_TIME := 0.55
var _charge_t := -1.0
var _shards: Node3D
var _gather: CPUParticles3D
var _charge_light: OmniLight3D
var _holder: Node3D
# Viewmodel feel
var _sway := Vector2.ZERO
var _sway_in := Vector2.ZERO
var _lean := 0.0
var _fidget := ""
var _fidget_t := 0.0
var _next_fidget := 6.0
var _last_shot_power := false

var _cooldown := 0.0
var _guppy_ready := true
var _return_total := GUPPY_RETURN
var guppy_ready: bool:
	get:
		return _guppy_ready
var _shake := 0.0
var _bob := 0.0
var _last_step := 0
var _vm_base := Vector3(0.3, -0.29, -0.6)
var _recoil := 0.0
var _t := 0.0
var _kick := 0.0
var _landed := false
var _landed_power := false
var _gup_react := ""
var _gup_react_t := 9.0
var _mouse := Vector2.ZERO
var _mouse_fire := false
var _mouse_power := false


## Settings menu changed something the player uses (field of view, look speed).
func apply_settings() -> void:
	sens_mult = GameSettings.sens
	if cam and not charging():
		cam.fov = GameSettings.fov


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)
	head = Node3D.new()
	head.position.y = 1.62
	add_child(head)
	cam = Camera3D.new()
	cam.fov = GameSettings.fov
	add_to_group("settings_listeners")
	cam.near = 0.03
	cam.far = 400.0
	head.add_child(cam)
	cam.current = true
	Look.add_outline(cam)
	# A soft lamp so the blaster and the ground at your feet read in the dark
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(0.7, 0.8, 1.0)
	lamp.light_energy = 0.6
	lamp.omni_range = 3.0
	lamp.position = Vector3(0.3, 0.2, -0.2)
	cam.add_child(lamp)
	_build_viewmodel()
	_build_body()


func _build_viewmodel() -> void:
	viewmodel = Node3D.new()
	viewmodel.position = _vm_base
	viewmodel.scale = Vector3.ONE * 0.8
	cam.add_child(viewmodel)
	muzzle = _blaster_meshes(viewmodel)
	var brass := Mat.std(Color(0.8, 0.55, 0.22), 0.3, 0.9)
	_build_cradle(brass)


## The Grub Blaster's body under `vm`; returns its muzzle point.
func _blaster_meshes(vm: Node3D) -> Node3D:
	# the modeled Grub Blaster (tools/blender/build_blaster.py) when it's there
	var model := BlasterArt.build(vm)
	if model:
		var mz0 := Node3D.new()
		mz0.position = BlasterArt.MUZZLE
		vm.add_child(mz0)
		return mz0
	var viewmodel := vm
	var metal := Mat.std(Color(0.22, 0.32, 0.35), 0.35, 0.75)
	var dark := Mat.std(Color(0.07, 0.08, 0.11), 0.5, 0.5)
	var brass := Mat.std(Color(0.8, 0.55, 0.22), 0.3, 0.9)
	var rust := Mat.std(Color(0.5, 0.24, 0.12), 0.7, 0.4)
	var teal := Mat.glow(Color(0.1, 0.8, 0.9), Color(0.1, 0.9, 1.0), 3.0)

	Mat.mesh(viewmodel, Mat.box(Vector3(0.13, 0.15, 0.46)), metal)
	Mat.mesh(viewmodel, Mat.box(Vector3(0.1, 0.06, 0.3)), dark, Vector3(0, -0.09, -0.06))
	Mat.mesh(viewmodel, Mat.box(Vector3(0.14, 0.065, 0.13)), rust, Vector3(0, 0.035, 0.13))
	Mat.mesh(viewmodel, Mat.cyl(0.042, 0.048, 0.32, 12), dark, Vector3(0, 0.01, -0.38), Vector3(90, 0, 0))
	for z: float in [-0.3, -0.44]:
		Mat.mesh(viewmodel, Mat.cyl(0.054, 0.054, 0.025, 12), brass, Vector3(0, 0.01, z), Vector3(90, 0, 0))
	Mat.mesh(viewmodel, Mat.torus(0.04, 0.066, 16), teal, Vector3(0, 0.01, -0.54), Vector3(90, 0, 0))
	var mz := Node3D.new()
	mz.position = Vector3(0, 0.01, -0.6)
	viewmodel.add_child(mz)
	Mat.mesh(viewmodel, Mat.box(Vector3(0.075, 0.18, 0.09)), dark, Vector3(0, -0.15, 0.13), Vector3(-18, 0, 0))
	Mat.mesh(viewmodel, Mat.cyl(0.036, 0.036, 0.2, 10), brass, Vector3(0.085, -0.02, 0.04), Vector3(90, 0, 0))
	Mat.mesh(viewmodel, Mat.sphere(0.016, 8, 4), teal, Vector3(-0.068, 0.05, 0.1))
	return mz


func _build_cradle(brass: StandardMaterial3D) -> void:
	# Guppy rides on top of the blaster in an open brass cradle
	var holder := Node3D.new()
	holder.position = Vector3(0, 0.12, -0.04)
	viewmodel.add_child(holder)
	if not BlasterArt.available():
		for x: float in [-0.055, 0.055]:
			Mat.mesh(holder, Mat.box(Vector3(0.022, 0.03, 0.3)), brass, Vector3(x, -0.035, 0.0))
		for z: float in [-0.12, 0.12]:
			Mat.mesh(holder, Mat.box(Vector3(0.13, 0.03, 0.022)), brass, Vector3(0, -0.035, z))
	chamber_guppy = GuppyRig.make(holder, 0.77, "chamber")
	chamber_guppy.scale = Vector3.ONE * 0.45
	chamber_guppy.position = Vector3(0, 0.035, -0.02)

	_holder = holder
	# Obsidian shards that grow out of Guppy as the Burst charges
	_shards = Node3D.new()
	_shards.position = chamber_guppy.position + Vector3(0, 0.01, 0)
	holder.add_child(_shards)
	var sh_mat := Mat.glow(GrubModel.OBSIDIAN, GrubModel.GUPPY_PURPLE, 2.2, 0.05)
	sh_mat.metallic = 0.5
	for i in 8:
		var a := TAU * float(i) / 8.0
		var piv := Node3D.new()
		piv.rotation = Vector3(0, 0, a)
		_shards.add_child(piv)
		Mat.mesh(piv, Mat.cyl(0.0, 0.016, 0.09, 4), sh_mat, Vector3(0, 0.07, 0.02 * float(i % 3)), Vector3(0, 0, 0))
	_shards.scale = Vector3.ZERO
	_shards.visible = false
	# Energy pulled into the chamber while charging
	_gather = CPUParticles3D.new()
	_gather.emitting = false
	_gather.amount = 40
	_gather.lifetime = 0.35
	_gather.local_coords = true
	_gather.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	_gather.emission_sphere_radius = 0.32
	_gather.gravity = Vector3.ZERO
	_gather.radial_accel_min = -9.0
	_gather.radial_accel_max = -6.0
	_gather.initial_velocity_min = 0.0
	_gather.initial_velocity_max = 0.1
	var gm := Mat.sphere(0.008, 4, 3)
	gm.material = Mat.glow(GrubModel.GUPPY_PURPLE, Color(0.9, 0.5, 1.0), 4.0)
	_gather.mesh = gm
	_gather.position = chamber_guppy.position
	holder.add_child(_gather)
	_charge_light = OmniLight3D.new()
	_charge_light.light_color = Color(0.75, 0.35, 1.0)
	_charge_light.light_energy = 0.0
	_charge_light.omni_range = 1.6
	_charge_light.position = Vector3(0, 0.08, 0)
	holder.add_child(_charge_light)

	# When the blaster is put away, Guppy rides on your shoulder
	# The top of your hoodie shoulder sits in the corner of the view; Guppy rides on it
	_shoulder = Node3D.new()
	_shoulder.position = _SHOULDER_BASE
	_shoulder.rotation = Vector3(0.22, 0.42, 0.0)
	cam.add_child(_shoulder)
	_shoulder_mat = Toon.mat(Color(0.1, 0.1, 0.11), {"rim": 0.2})
	var pad := MeshInstance3D.new()
	var pm := SphereMesh.new()
	pm.radial_segments = 20
	pm.rings = 10
	pad.mesh = pm
	pad.material_override = _shoulder_mat
	pad.scale = Vector3(0.42, 0.17, 0.44)
	pad.position = Vector3(0.0, -0.08, 0.08)
	pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shoulder.add_child(pad)
	# a seam across the top so it reads as cloth
	var seam := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.19
	tm.outer_radius = 0.2
	seam.mesh = tm
	seam.material_override = Toon.mat(Color(0.06, 0.06, 0.07))
	seam.scale = Vector3(1.0, 1.0, 1.05)
	seam.rotation = Vector3(0, 0, 1.45)
	seam.position = Vector3(0.0, -0.1, 0.08)
	seam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shoulder.add_child(seam)
	shoulder_guppy = GuppyRig.make(_shoulder, 0.77, "ride", "ground")
	shoulder_guppy.scale = Vector3.ONE * 0.33
	shoulder_guppy.position = Vector3(-0.01, 0.0, 0.0)
	_shoulder.visible = false


func _physics_process(dt: float) -> void:
	_t += dt
	if not alive:
		return
	if frozen:
		_mouse = Vector2.ZERO
		_mouse_fire = false
		_mouse_power = false
		velocity.x = 0.0
		velocity.z = 0.0
		if not is_on_floor():
			velocity.y -= GRAVITY * dt
		move_and_slide()
		return
	var look := Vector2.ZERO
	if touch:
		look = touch.consume_look()
	if pc_mode:
		look += _mouse * MOUSE_SCALE * sens_mult
		_mouse = Vector2.ZERO
	if GameSettings.invert_y:
		look.y = -look.y
	# Aim help: the crosshair gets a little "sticky" over the Raider and,
	# while you're actively aiming, drifts gently onto him.
	var assist := _assist_info()
	var sens := LOOK_SENS * (0.6 if assist.near else 1.0)
	yaw -= look.x * sens
	pitch = clampf(pitch - look.y * sens, -1.35, 1.35)
	var aiming := look.length() > 0.5 or (touch and touch.move_vector.length() > 0.2)
	if assist.near and aiming:
		var pull := minf(dt * 4.0, 1.0)
		yaw = lerp_angle(yaw, assist.yaw, pull * 0.35)
		pitch = lerpf(pitch, assist.pitch, pull * 0.25)
	rotation.y = yaw
	head.rotation.x = pitch + _kick

	var input := Vector2.ZERO
	if touch:
		input = touch.move_vector
	if Input.is_key_pressed(KEY_W): input.y -= 1
	if Input.is_key_pressed(KEY_S): input.y += 1
	if Input.is_key_pressed(KEY_A): input.x -= 1
	if Input.is_key_pressed(KEY_D): input.x += 1
	if input.length() > 1.0:
		input = input.normalized()
	var dir := transform.basis * Vector3(input.x, 0, input.y)
	crouching = pc_mode and (Input.is_key_pressed(KEY_C) or Input.is_key_pressed(KEY_CTRL))
	var spd := SPEED * (SPRINT if pc_mode and Input.is_key_pressed(KEY_SHIFT) and not crouching else 1.0)
	if crouching:
		spd *= 0.55
	velocity.x = lerpf(velocity.x, dir.x * spd, minf(12.0 * dt, 1.0))
	velocity.z = lerpf(velocity.z, dir.z * spd, minf(12.0 * dt, 1.0))
	if not is_on_floor():
		velocity.y -= GRAVITY * dt
	var want_jump := Input.is_key_pressed(KEY_SPACE)
	if touch and touch.consume_jump():
		want_jump = true
	if want_jump and is_on_floor() and not crouching:
		velocity.y = JUMP
		_body_oneshot("jump", 0.3)
	move_and_slide()

	if (touch and touch.fire_held) or Input.is_key_pressed(KEY_F) or _mouse_fire:
		try_fire()
	if touch:
		if touch.consume_holster() and armed and carried == null and not holster_locked and weapon_equipped:
			set_drawn(not drawn)
		if touch.consume_drop() and carried:
			_drop_carried(false)
		if touch.consume_view():
			set_third_person(not third_person)
	var want_power := _mouse_power
	_mouse_power = false
	if (touch and touch.consume_power()) or Input.is_key_pressed(KEY_Q) or want_power:
		try_power()

	_throw_cd = maxf(_throw_cd - dt, 0.0)
	_cooldown -= dt
	if not _guppy_ready and _cooldown <= 0.0:
		_guppy_return()
	if touch:
		touch.power_ratio = power / 100.0
		touch.guppy_loaded = _guppy_ready
	if global_position.y < -20.0:
		main.respawn_player()


func _unhandled_input(e: InputEvent) -> void:
	if not pc_mode:
		return
	if e is InputEventKey and e.pressed and not e.echo and not frozen and alive:
		if e.keycode == KEY_H and armed and carried == null and not holster_locked and weapon_equipped:
			set_drawn(not drawn)
		elif e.keycode == KEY_X and main.story and main.story.pack_allowed():
			main.story.quick_use()
		elif e.keycode == KEY_I and main.story and main.story.pack_allowed():
			main.story.open_inventory()
		elif e.keycode == KEY_E:
			_use_or_drop()
			_body_oneshot("interact")
		elif e.keycode == KEY_G and carried:
			_drop_carried(false)
		elif e.keycode == KEY_V:
			set_third_person(not third_person)
	if e is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_mouse += (e as InputEventMouseMotion).relative
			_sway_in += (e as InputEventMouseMotion).relative * sens_mult
	elif e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			# First click back in the window grabs the mouse again
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_mouse_fire = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			_mouse_power = true


## The blaster's live numbers: your Grub's skills times the equipped mods.
func stats() -> Dictionary:
	return Items.blaster_stats(grub, mods)


func set_drawn(on: bool) -> void:
	drawn = on
	viewmodel.visible = on and armed and weapon_equipped and not third_person
	_shoulder.visible = armed and (not on or not weapon_equipped) and not third_person


func _use_or_drop() -> void:
	if carried:
		_drop_carried(false)
		return
	# Look for something to pick up
	var space := get_world_3d().direct_space_state
	var from := head.global_position
	var to := from - cam.global_transform.basis.z * 2.6
	var q := PhysicsRayQueryParameters3D.create(from, to, 16)
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return
	var pr := hit.collider as Prop
	if pr and not pr.held:
		carried = pr
		pr.pick()


func _drop_carried(throw: bool) -> void:
	if not carried:
		return
	var fwd := -cam.global_transform.basis.z
	carried.drop(fwd * (11.0 if throw else 1.2) + Vector3(0, 1.5 if throw else 0.0, 0))
	carried = null


## Use a Grub's saved data: stats, unlocks and its color variant.
func apply_grub(g: Dictionary) -> void:
	grub = g
	burst_unlocked = GrubData.burst_unlocked(g)
	var col := GrubData.variant_color(g)
	if col == trim_color:
		return
	trim_color = col
	var on: bool = g.get("variant", "nightglass") != "nightglass"
	for rig: GuppyRig in [chamber_guppy, shoulder_guppy, _tp_chamber, _tp_shoulder]:
		if rig:
			rig.set_variant(col, on)


## Clears held mouse buttons, used when a menu opens.
func release_inputs() -> void:
	_mouse_fire = false
	_mouse_power = false
	_mouse = Vector2.ZERO


func _process(dt: float) -> void:
	if carried:
		var target := cam.global_position - cam.global_transform.basis.z * 1.1 + Vector3(0.0, -0.32, 0.0)
		if third_person:
			target = global_position - global_basis.z * 0.7 + Vector3(0, 1.15, 0)
		carried.global_position = carried.global_position.lerp(target, minf(dt * 18.0, 1.0))
		carried.rotation.y += dt * 0.6
	var hs := Vector2(velocity.x, velocity.z).length()
	_bob += dt * hs * 1.7
	# footsteps on the view bob's down-beats; the surface follows where you are
	var step_i := int(floor(_bob / PI))
	if step_i != _last_step:
		_last_step = step_i
		if is_on_floor() and hs > 1.0 and main != null and "sfx" in main:
			var x := global_position.x
			var surf := "stone" if x > 2500.0 else ("wood" if x > 1500.0 else "grass")
			main.sfx.play("step_%s_%d" % [surf, randi() % 4], -15.0 + minf(hs / (SPEED * SPRINT), 1.0) * 4.0, 0.08)
	var amt := minf(hs / SPEED, 1.0)
	_recoil = maxf(_recoil - dt * 5.0, 0.0)
	# Sway: the blaster lags behind your look and leans into strafes
	if touch:
		_sway_in += touch._look * 0.5
	_sway = _sway.lerp(_sway_in.limit_length(60.0), minf(dt * 10.0, 1.0))
	_sway_in = _sway_in.lerp(Vector2.ZERO, minf(dt * 12.0, 1.0))
	var side := velocity.dot(global_basis.x) / SPEED
	_lean = lerpf(_lean, -side * 0.06, minf(dt * 8.0, 1.0))
	var charge := clampf(_charge_t / CHARGE_TIME, 0.0, 1.0) if _charge_t >= 0.0 else 0.0
	viewmodel.position = _vm_base + Vector3(sin(_bob) * 0.012, absf(cos(_bob)) * 0.012, 0) * amt \
			+ Vector3(0, 0, 0.07) * _recoil \
			+ Vector3(-_sway.x, _sway.y, 0) * 0.0006 \
			+ Vector3(0, -0.015, 0.04) * charge
	viewmodel.rotation.x = 0.25 * _recoil + _sway.y * 0.0015 + charge * 0.06
	if _shoulder and _shoulder.visible:
		# your shoulder rocks with your stride; Guppy holds on
		_shoulder.position = _SHOULDER_BASE + Vector3(sin(_bob) * 0.008, absf(cos(_bob)) * 0.014 - 0.01, 0) * amt \
				+ Vector3(-_sway.x, _sway.y, 0) * 0.0003
	viewmodel.rotation.y = -_sway.x * 0.0012
	viewmodel.rotation.z = _lean + _sway.x * 0.0008
	_kick = lerpf(_kick, 0.0, minf(dt * 9.0, 1.0))

	# Obsidian Burst wind-up
	if _charge_t >= 0.0:
		if not alive or frozen or not drawn or carried:
			_cancel_charge()
		else:
			_charge_t += dt
			main.hud.power_charge = charge
			_charge_light.light_energy = charge * 4.0
			_shake = maxf(_shake, charge * 0.18)
			if _charge_t >= CHARGE_TIME:
				_launch_burst()
	# Shards: grow while charging, sit half-out and pulse while the Burst is ready
	var shard_target := 0.0
	if _charge_t >= 0.0:
		shard_target = 0.6 + charge * 1.0
	elif power >= 100.0 and _guppy_ready and drawn:
		shard_target = 0.55 + 0.08 * sin(_t * 6.0)
	_shards.visible = shard_target > 0.01 or _shards.scale.x > 0.02
	var sc := move_toward(_shards.scale.x, shard_target, dt * 4.0)
	_shards.scale = Vector3.ONE * sc
	_shards.rotation.z += dt * (1.0 + charge * 10.0)
	_shards.visible = _shards.visible and chamber_guppy.visible

	if chamber_guppy:
		_gup_react_t += dt
		var ry := sin(_t * 2.0) * 0.25
		var rz := sin(_t * 3.1) * 0.08
		var py := 0.035
		var px := 0.0
		var gs := 0.45
		var rt := _gup_react_t
		# Moving: he leans against the run and grips on
		rz += _lean * 2.0
		ry -= _sway.x * 0.004
		match _gup_react:
			"happy", "cheer":
				# little hops and a spin
				var hops := 3.0 if _gup_react == "cheer" else 2.0
				var dur := 0.9 if _gup_react == "cheer" else 0.55
				if rt < dur:
					py += absf(sin(rt / dur * PI * hops)) * 0.05
					ry += rt / dur * TAU
			"hurt":
				if rt < 0.5:
					rz += sin(rt * 70.0) * 0.18 * (1.0 - rt / 0.5)
					py -= 0.012 * (1.0 - rt / 0.5)
		# Idle fidgets so he feels alive between fights
		if _guppy_ready and _gup_react_t > 1.0 and _charge_t < 0.0:
			_next_fidget -= dt
			if _next_fidget <= 0.0 and _fidget == "":
				_fidget = ["look", "stretch", "hop", "shake"][randi() % 4]
				_fidget_t = 0.0
				_next_fidget = randf_range(5.0, 9.0)
		if _fidget != "":
			_fidget_t += dt
			var f := _fidget_t
			match _fidget:
				"look":
					ry += sin(clampf(f / 1.6, 0.0, 1.0) * TAU) * 0.9
					if f > 1.6: _fidget = ""
				"stretch":
					var k := sin(clampf(f / 0.9, 0.0, 1.0) * PI)
					chamber_guppy.scale = Vector3(0.45 * (1.0 - 0.12 * k), 0.45 * (1.0 + 0.25 * k), 0.45 * (1.0 + 0.2 * k))
					if f > 0.9:
						_fidget = ""
						chamber_guppy.scale = Vector3.ONE * 0.45
				"hop":
					py += absf(sin(clampf(f / 0.5, 0.0, 1.0) * PI)) * 0.03
					if f > 0.5: _fidget = ""
				"shake":
					rz += sin(f * 50.0) * 0.12 * maxf(1.0 - f / 0.6, 0.0)
					if f > 0.6: _fidget = ""
		# Charging: he crouches, trembles and swells
		if _charge_t >= 0.0:
			px = sin(_t * 90.0) * 0.004 * charge
			py -= 0.01 * charge
			gs = 0.45 * (1.0 + 0.35 * charge)
			chamber_guppy.scale = Vector3(gs * 1.1, gs * 0.85, gs * 1.05)
		elif _fidget != "stretch" and chamber_guppy.scale.y > 0.05 and absf(chamber_guppy.scale.x - 0.45) > 0.001 and _gup_react != "lockin":
			chamber_guppy.scale = chamber_guppy.scale.lerp(Vector3.ONE * 0.45, minf(dt * 10.0, 1.0))
		chamber_guppy.rotation.y = ry
		chamber_guppy.rotation.z = rz
		chamber_guppy.position.y = py
		chamber_guppy.position.x = px
		chamber_guppy.want(_guppy_clip())
	if shoulder_guppy and shoulder_guppy.visible:
		shoulder_guppy.want("alert" if _enemy_near() else "ride")
	_shake = maxf(_shake - dt * 2.5, 0.0)
	head.position.y = lerpf(head.position.y, EYE_CROUCH if crouching else EYE_STAND, minf(dt * 10.0, 1.0))
	_tp_cam_off = _tp_cam_off.lerp(_third_person_offset(), minf(dt * 12.0, 1.0))
	cam.position = _tp_cam_off + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * 0.06 * GameSettings.shake_mult()
	_update_body(dt)


func _aim_dir() -> Vector3:
	var fwd := -cam.global_basis.z
	var origin := cam.global_position
	var target := origin + fwd * 80.0
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(origin, target, 1 | 8)
	q.exclude = [get_rid()]
	var r := space.intersect_ray(q)
	if not r.is_empty():
		target = r.position
	# Aim assist: if the crosshair is close to the Raider, send Guppy at his
	# chest, leading him if he's strafing.
	var raider: Node3D = main.raider
	if raider and raider.alive:
		var chest: Vector3 = raider.global_position + Vector3(0, 1.25, 0)
		var to := chest - origin
		var d := to.length()
		var cone := deg_to_rad(lerpf(14.0, 7.0, clampf(d / 40.0, 0.0, 1.0)))
		if d < 45.0 and fwd.angle_to(to) < cone:
			var flat_v: Vector3 = raider.velocity * Vector3(1, 0, 1)
			target = chest + flat_v * (d / 44.0)
	return (target - shot_origin()).normalized()


func _assist_info() -> Dictionary:
	var out := {"near": false, "yaw": yaw, "pitch": pitch}
	var raider: Node3D = main.raider if main else null
	if raider == null or not raider.alive or cam == null:
		return out
	var chest: Vector3 = raider.global_position + Vector3(0, 1.25, 0)
	var to := chest - cam.global_position
	var d := to.length()
	if d > 40.0 or d < 1.0:
		return out
	var fwd := -cam.global_basis.z
	if fwd.angle_to(to) > deg_to_rad(lerpf(10.0, 5.0, d / 40.0)):
		return out
	out.near = true
	out.yaw = atan2(-to.x, -to.z)
	out.pitch = atan2(to.y, Vector2(to.x, to.z).length())
	return out


func try_fire() -> void:
	if _throw_cd > 0.0:
		return
	if carried:
		_drop_carried(true)
		_throw_cd = 0.4
		_mouse_fire = false
		return
	if not _guppy_ready or not alive or not armed or frozen or not drawn or not weapon_equipped:
		return
	_guppy_ready = false
	var st := stats()
	_cooldown = float(st["return"])
	_return_total = _cooldown
	chamber_guppy.visible = false
	_landed = false
	var fdir := _aim_dir()
	main.spawn_shot(shot_origin(), fdir, float(st.speed), true, float(st.damage), false, self)
	FX.muzzle(main, shot_origin(), fdir, trim_color.lerp(Color(0.4, 0.95, 1.0), 0.4))
	main.sfx.play("muzzle", -9.0)
	_last_shot_power = false
	_fidget = ""
	_body_oneshot("shoot")
	_recoil = 1.0
	_kick = 0.03
	_shake = maxf(_shake, 0.2)


func try_power() -> void:
	if power < 100.0 or not _guppy_ready or not alive or not armed or frozen or not drawn or carried or not weapon_equipped:
		return
	if not burst_unlocked or burst_hold:
		return
	if _charge_t >= 0.0:
		return
	# Wind-up: Guppy hunkers down, shards grow, energy gathers
	_charge_t = 0.0
	_gather.emitting = true
	_shards.visible = true
	main.sfx.play("charge", -2.0, 0.0)
	main.sfx.guppy("power", true, 0.0)
	main.hud.power_charge = 0.001
	var tw := create_tween()
	tw.tween_property(cam, "fov", GameSettings.fov - 8.0, CHARGE_TIME).set_trans(Tween.TRANS_SINE)


func charging() -> bool:
	return _charge_t >= 0.0


func _cancel_charge() -> void:
	_charge_t = -1.0
	_gather.emitting = false
	_charge_light.light_energy = 0.0
	chamber_guppy.scale = Vector3.ONE * 0.45
	chamber_guppy.position.x = 0.0
	main.hud.power_charge = 0.0
	create_tween().tween_property(cam, "fov", GameSettings.fov, 0.2)


func _launch_burst() -> void:
	_charge_t = -1.0
	_gather.emitting = false
	_charge_light.light_energy = 0.0
	main.hud.power_charge = 0.0
	_last_shot_power = true
	power = 0.0
	_guppy_ready = false
	_cooldown = 1.1
	_return_total = 1.1
	chamber_guppy.visible = false
	_landed = false
	var bdir := _aim_dir()
	var bst := stats()
	main.spawn_shot(shot_origin(), bdir, float(bst.speed) * 0.86, true, float(bst.burst), true, self)
	FX.muzzle(main, shot_origin(), bdir, GrubModel.GUPPY_PURPLE, true)
	_shards.visible = false
	_body_oneshot("shoot")
	_recoil = 1.6
	_kick = 0.09
	_shake = 1.0
	var tw := create_tween()
	tw.tween_property(cam, "fov", GameSettings.fov + 14.0, 0.08).set_ease(Tween.EASE_OUT)
	tw.tween_property(cam, "fov", GameSettings.fov, 0.45).set_trans(Tween.TRANS_SINE)
	main.hud.power = 0.0
	main.hud.power_burst()


func _guppy_return() -> void:
	_guppy_ready = true
	chamber_guppy.visible = true
	chamber_guppy.scale = Vector3.ONE * 0.1
	create_tween().tween_property(chamber_guppy, "scale", Vector3.ONE * 0.45, 0.18) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	main.sfx.play("lockin", -8.0)
	if _last_shot_power:
		# Back from Obsidian form: a puff of dark glass as he settles
		FX.burst(main, muzzle.global_position + cam.global_basis.y * 0.05, GrubModel.OBSIDIAN, GrubModel.GUPPY_PURPLE, 12, 0.3, false)
		_last_shot_power = false
	if _landed:
		# He's proud of himself
		guppy_react("happy")
		main.sfx.guppy("happy")
	elif randf() < 0.3:
		main.sfx.guppy("lockin", false, -6.0)


## Called when the shot Guppy was just fired as hits the Raider.
func on_shot_landed(was_power: bool) -> void:
	_landed = true
	_landed_power = was_power


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func guppy_react(kind: String) -> void:
	_gup_react = kind
	_gup_react_t = 0.0
	if chamber_guppy and kind == "hurt":
		chamber_guppy.one_shot("hit")


## Matches the shoulder in the corner of the view to the outfit you wear.
func set_outfit(outfit: String) -> void:
	var pal: Dictionary = PlayerArt.PALETTES.get(outfit, {})
	if _shoulder_mat:
		_shoulder_mat.set_shader_parameter("albedo", (pal.get("hoodie", Color(0.15, 0.15, 0.17)) as Color).darkened(0.35))


## Which animation the blaster Guppy should be playing right now.
func _guppy_clip() -> String:
	if _charge_t >= 0.0:
		return "charge"
	if _gup_react in ["happy", "cheer"] and _gup_react_t < (0.9 if _gup_react == "cheer" else 0.55):
		return "happy"
	match _fidget:
		"look": return "look"
		"hop": return "bounce"
	if _enemy_near():
		return "anticipate"
	return "chamber"


var _enemy_check_t := 0.0
var _enemy_near_cached := false


## A live enemy within 18 m (checked a few times a second).
func _enemy_near() -> bool:
	_enemy_check_t -= get_physics_process_delta_time()
	if _enemy_check_t > 0.0:
		return _enemy_near_cached
	_enemy_check_t = 0.3
	_enemy_near_cached = false
	for e in get_tree().get_nodes_in_group("enemy"):
		var n := e as Node3D
		if n and n.visible and bool(n.get("alive")) and n.global_position.distance_to(global_position) < 18.0:
			_enemy_near_cached = true
			break
	return _enemy_near_cached


func guppy_return_progress() -> float:
	if _guppy_ready:
		return 1.0
	return clampf(1.0 - _cooldown / maxf(_return_total, 0.01), 0.0, 1.0)


func add_power(dmg: float) -> void:
	if not burst_unlocked:
		return
	var was := power
	var cst := stats()
	power = minf(100.0, power + dmg / float(cst.damage) * 12.0 * float(cst.charge))
	if was < 100.0 and power >= 100.0:
		main.sfx.play("power_ready", -3.0, 0.0)
		Sfx.buzz(60)
	main.hud.power = power / 100.0


func take_damage(d: float) -> void:
	if not alive:
		return
	health = maxf(health - d, 0.0)
	_shake = maxf(_shake, 0.5)
	_kick = -0.04
	main.sfx.play("player_hurt", -2.0)
	Sfx.buzz(70)
	if _guppy_ready:
		guppy_react("hurt")
		main.sfx.guppy("hurt", false, -4.0)
	main.hud.health = health / 100.0
	main.hud.hurt()
	if health <= 0.0:
		alive = false
		died.emit()



# ================================================================ your body
## The rigged player model: drawn in third person, and only as a shadow in
## first person. Carries the same Grub Blaster and the same Guppy.
func _build_body() -> void:
	body = PlayerModel.build(self, _look, true, "idle", 2.2, 1.86)
	if body == null:
		return
	_body_ap = PlayerModel.anim_player(body)
	# we step his animation ourselves, so the aim bend can go on top of it
	if _body_ap:
		_body_ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var sks := body.find_children("*", "Skeleton3D", true, false)
	if sks.size() > 0:
		_body_sk = sks[0]
		for bn in ["spine", "chest", "head"]:
			_aim_bones.append(_body_sk.find_bone(bn))
	_tp_shoulder = PlayerModel.shoulder_guppy(body)
	if _tp_shoulder:
		_tp_shoulder.personality = false
	var att := PlayerModel.attach(body, "hand.R")
	if att:
		# Seat the blaster in the right hand: measure the hand in the aiming
		# pose once, so the barrel points straight ahead from the grip there.
		var sk := att.get_parent() as Skeleton3D
		var hb := sk.find_bone("hand.R")
		_body_ap.play("aim_idle", 0.0)
		_body_ap.seek(0.0, true)
		var hand := sk.get_bone_global_pose(hb)
		var want := Basis(Vector3.UP, PI)      # barrel along his front (+Z in the skeleton)
		var orient := Node3D.new()
		orient.transform = Transform3D(hand.basis.inverse() * want,
				hand.basis.inverse() * (want * Vector3(0.0, 0.03, -0.05)))
		att.add_child(orient)
		_body_ap.play("idle", 0.0)
		_tp_blaster = Node3D.new()
		_tp_blaster.scale = Vector3.ONE * 0.9
		_tp_blaster.position = Vector3(0, 0.15, -0.13) * 0.9   # grip at the hand
		orient.add_child(_tp_blaster)
		_tp_muzzle = _blaster_meshes(_tp_blaster)
		var holder := Node3D.new()
		holder.position = Vector3(0, 0.12, -0.04)
		_tp_blaster.add_child(holder)
		var brass := Mat.std(Color(0.8, 0.55, 0.22), 0.3, 0.9)
		if not BlasterArt.available():
			for x: float in [-0.055, 0.055]:
				Mat.mesh(holder, Mat.box(Vector3(0.022, 0.03, 0.3)), brass, Vector3(x, -0.035, 0.0))
		_tp_chamber = GuppyRig.make(holder, 0.77, "chamber")
		_tp_chamber.scale = Vector3.ONE * 0.45
		_tp_chamber.position = Vector3(0, 0.035, -0.02)
	# a soft fill that travels with the third-person camera so you read in the dark
	_tp_fill = OmniLight3D.new()
	_tp_fill.light_color = Color(0.8, 0.82, 1.0)
	_tp_fill.light_energy = 0.9
	_tp_fill.omni_range = 4.5
	_tp_fill.shadow_enabled = false
	_tp_fill.position = Vector3(-0.4, 0.5, 0.4)
	cam.add_child(_tp_fill)
	_apply_view()


## Switches between first person and the over-the-shoulder view.
func set_third_person(on: bool) -> void:
	third_person = on
	_apply_view()


func _apply_view() -> void:
	if viewmodel:
		viewmodel.visible = drawn and armed and weapon_equipped and not third_person
	if _shoulder:
		_shoulder.visible = armed and (not drawn or not weapon_equipped) and not third_person
	if _tp_fill:
		_tp_fill.visible = third_person
	if body:
		var mode := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if third_person and not _tp_close \
				else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		for gi in body.find_children("*", "GeometryInstance3D", true, false):
			(gi as GeometryInstance3D).cast_shadow = mode


## Your look from the wardrobe, on your body and the shoulder in view.
func set_look(look: Dictionary) -> void:
	_look = PlayerLook.normalize(look)
	if body:
		PlayerModel.apply_look(body, _look)
		_apply_view()
	if _shoulder_mat:
		_shoulder_mat.set_shader_parameter("albedo", PlayerLook.jacket_color(_look).darkened(0.35))


func shot_origin() -> Vector3:
	if third_person and _tp_muzzle:
		return _tp_muzzle.global_position
	return muzzle.global_position


## Where the camera sits relative to the head: nothing in first person;
## over the right shoulder in third, pulled in if a wall is in the way.
func _third_person_offset() -> Vector3:
	if not third_person:
		return Vector3.ZERO
	# Two sweeps with a small ball: head out to the shoulder, then shoulder back.
	# Walls and rocks push the camera in toward the shoulder (never into your
	# head), so the crosshair stays clear.
	_tp_probe.radius = 0.24
	var from := head.global_position
	var side := head.to_global(Vector3(TP_OFFSET.x, TP_OFFSET.y, 0.0))
	var shoulder := from.lerp(side, _tp_sweep(from, side))
	var back := shoulder + (head.to_global(TP_OFFSET) - side)
	var end := shoulder.lerp(back, _tp_sweep(shoulder, back))
	var close := end.distance_to(shoulder) < TP_CLOSE
	if close != _tp_close:
		_tp_close = close
		_apply_view()
	return head.to_local(end)


## How far (0..1) a ball can move from a to b before touching the world.
func _tp_sweep(a: Vector3, b: Vector3) -> float:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _tp_probe
	q.transform = Transform3D(Basis(), a)
	q.motion = b - a
	q.collision_mask = 1
	q.exclude = [get_rid()]
	var res := get_world_3d().direct_space_state.cast_motion(q)
	return res[0] if res.size() > 0 else 1.0


func _body_oneshot(anim: String, hold: float = -1.0) -> void:
	if _body_ap == null or not _body_ap.has_animation(anim):
		return
	# a shot while moving doesn't stop the legs; the arms kick in the blaster
	if anim == "shoot" and Vector2(velocity.x, velocity.z).length() > 0.5:
		return
	_body_ap.play(anim, 0.06)
	_body_ap.speed_scale = 1.0
	_body_anim = anim
	_oneshot_t = hold if hold > 0.0 else _body_ap.get_animation(anim).length


## Picks the body animation from what you're doing, and keeps the blaster
## and Guppy on the body in step with the first-person ones.
func _update_body(dt: float) -> void:
	if body == null:
		return
	var weapon_up := armed and drawn and weapon_equipped and carried == null
	var guppy_home := _guppy_ready
	if _tp_blaster:
		_tp_blaster.visible = weapon_up
	if _tp_chamber:
		_tp_chamber.visible = weapon_up and chamber_guppy.visible
		if _tp_chamber.visible:
			_tp_chamber.want(_guppy_clip())
	if _tp_shoulder:
		_tp_shoulder.visible = not weapon_up and guppy_home
		if _tp_shoulder.visible:
			_tp_shoulder.want("alert" if _enemy_near() else "ride")
	if _body_ap == null:
		return
	_body_ap.advance(dt)
	_bend_to_aim(dt, weapon_up)
	var hs := Vector2(velocity.x, velocity.z).length()
	var grounded := is_on_floor()
	if not grounded:
		_air_t += dt
	else:
		if _air_t > 0.45 and alive:
			_air_t = 0.0
			_body_oneshot("land")
		_air_t = 0.0
	_oneshot_t -= dt
	if _oneshot_t > 0.0:
		return
	var sprint := pc_mode and Input.is_key_pressed(KEY_SHIFT) and not crouching and hs > 1.0
	# the move in his own frame (x right, y forward) picks strafes and backpedals
	var local := Vector2(velocity.dot(global_basis.x), velocity.dot(-global_basis.z))
	var anim := "idle"
	var spd := 1.0
	var blend := 0.22
	if frozen or not alive:
		anim = "idle"
	elif not grounded and _air_t > 0.15:
		anim = "fall"
	elif crouching:
		anim = "crouch_walk" if hs > 0.4 else ("crouch_aim" if weapon_up else "crouch")
		spd = clampf(hs / 2.4, 0.6, 1.6) * (-1.0 if hs > 0.4 and local.y < -0.6 else 1.0)
	elif hs < 0.4:
		anim = "aim_idle" if weapon_up else "idle"
		blend = 0.28
	elif sprint and local.y > hs * 0.7:
		anim = "sprint"
	else:
		var base := ("aim_" if weapon_up else "") + ("walk" if hs < 3.5 else "run")
		anim = Gait.directional(_body_ap, base, local, _body_anim)
	if anim in Gait.loop_names():
		spd = Gait.rate("player", anim, hs, body, 0.0, 0.5, 2.2)
	if anim != _body_anim:
		_body_ap.play(anim, blend)
		_body_anim = anim
	# ease the playback rate so speeding up and slowing down flows
	_body_speed = lerpf(_body_speed, spd, minf(dt * 8.0, 1.0)) if signf(spd) == signf(_body_speed) else spd
	_body_ap.speed_scale = _body_speed



## His spine, chest and head bend toward where you look, so the blaster
## follows your aim up and down in third person.
func _bend_to_aim(dt: float, weapon_up: bool) -> void:
	if _body_sk == null or _aim_bones.size() < 3:
		return
	var want := pitch * (1.0 if weapon_up else 0.45)
	_aim_bend = lerpf(_aim_bend, want, minf(dt * 14.0, 1.0))
	var shares := [0.3, 0.45, 0.25]
	for k in 3:
		var bi: int = _aim_bones[k]
		if bi < 0:
			continue
		var q := _body_sk.get_bone_pose_rotation(bi) * Quaternion(Vector3.RIGHT, -_aim_bend * shares[k])
		_body_sk.set_bone_pose_rotation(bi, q)
