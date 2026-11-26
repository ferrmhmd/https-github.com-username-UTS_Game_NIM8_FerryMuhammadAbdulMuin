extends CharacterBody3D

# Signals untuk komunikasi ke HUD tanpa coupling langsung
signal jump_boost_updated(time_left: float, max_duration: float)
signal jump_boost_ended
signal player_fell

const SPEED: float = 5.5
const BASE_JUMP_VELOCITY: float = 5.4
const ROTATION_SPEED: float = 11.0

@export var mouse_sensitivity: float = 0.003
@export var camera_follow_speed: float = 2.4
@export var fall_threshold_y: float = -4.0

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

# Variabel status terenkapsulasi (konvensi private dengan awalan _)
var _current_jump_velocity: float = BASE_JUMP_VELOCITY
var _boost_duration: float = 5.0
var _boost_time_left: float = 0.0
var _is_boost_active: bool = false
var _has_fallen: bool = false
var _manual_camera_timer: float = 0.0

@onready var camera_pivot: Node3D = get_node_or_null("CameraPivot")
@onready var spring_arm: SpringArm3D = get_node_or_null("CameraPivot/SpringArm3D")
@onready var model: Node3D = _find_model_node()
@onready var anim_player: AnimationPlayer = _find_animation_player()

func _ready() -> void:
	add_to_group("player")
	_ensure_input_actions()
	_current_jump_velocity = BASE_JUMP_VELOCITY
	if camera_pivot != null:
		camera_pivot.top_level = true
		camera_pivot.global_position = global_position + Vector3(0.0, 1.65, 0.0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_play_anim(["idle", "Idle"])

func _unhandled_input(event: InputEvent) -> void:
	if camera_pivot == null:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_pivot.rotate_y(-event.relative.x * mouse_sensitivity)
		camera_pivot.rotation.x = clamp(
			camera_pivot.rotation.x - event.relative.y * mouse_sensitivity,
			deg_to_rad(-55.0),
			deg_to_rad(35.0)
		)
		_manual_camera_timer = 1.2
	elif event is InputEventMouseButton and spring_arm != null:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			spring_arm.spring_length = clamp(spring_arm.spring_length - 0.4, 2.5, 7.5)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			spring_arm.spring_length = clamp(spring_arm.spring_length + 0.4, 2.5, 7.5)

func _physics_process(delta: float) -> void:
	# Otomatis reload jika karakter terjatuh keluar dari arena
	if not _has_fallen and global_position.y < fall_threshold_y:
		_has_fallen = true
		player_fell.emit()
		get_tree().call_deferred("reload_current_scene")
		return

	if _manual_camera_timer > 0.0:
		_manual_camera_timer -= delta

	if _is_boost_active:
		_update_boost_timer(delta)

	if not is_on_floor():
		velocity.y -= gravity * delta

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = _current_jump_velocity

	# Gerakan karakter selalu mengikuti sudut pandang kamera saat ini
	var input_dir := Input.get_vector("left", "right", "forward", "back")
	var cam_yaw := camera_pivot.rotation.y if camera_pivot != null else rotation.y
	var cam_basis := Basis(Vector3.UP, cam_yaw)
	var direction := (cam_basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()

	if direction != Vector3.ZERO:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED

		# Putar model karakter menghadap arah gerak secara halus
		if model != null:
			var target_angle := atan2(direction.x, direction.z)
			model.rotation.y = lerp_angle(model.rotation.y, target_angle, ROTATION_SPEED * delta)

		# Kamera fleksibel mengikuti arah gerak secara lembut saat pemain tidak sedang menggeser mouse
		if camera_pivot != null and _manual_camera_timer <= 0.0 and abs(input_dir.x) > 0.1:
			var follow_yaw := atan2(-direction.x, -direction.z)
			camera_pivot.rotation.y = lerp_angle(camera_pivot.rotation.y, follow_yaw, camera_follow_speed * delta * 0.45)
	else:
		velocity.x = move_toward(velocity.x, 0.0, SPEED)
		velocity.z = move_toward(velocity.z, 0.0, SPEED)

	move_and_slide()
	_update_camera_position(delta)
	_update_animation(direction)

func _update_camera_position(delta: float) -> void:
	if camera_pivot == null:
		return
	var target_pos := global_position + Vector3(0.0, 1.65, 0.0)
	camera_pivot.global_position = camera_pivot.global_position.lerp(target_pos, 16.0 * delta)

# Setter / fungsi publik untuk mengubah status lompat terenkapsulasi
func activate_jump_boost(multiplier: float = 1.3, duration: float = 5.0) -> void:
	_boost_duration = duration
	_boost_time_left = duration
	_current_jump_velocity = BASE_JUMP_VELOCITY * multiplier
	_is_boost_active = true
	jump_boost_updated.emit(_boost_time_left, _boost_duration)

func get_boost_time_left() -> float:
	return _boost_time_left

func is_jump_boost_active() -> bool:
	return _is_boost_active

func _update_boost_timer(delta: float) -> void:
	_boost_time_left -= delta
	if _boost_time_left <= 0.0:
		_boost_time_left = 0.0
		_is_boost_active = false
		_current_jump_velocity = BASE_JUMP_VELOCITY
		jump_boost_ended.emit()
	else:
		jump_boost_updated.emit(_boost_time_left, _boost_duration)

func _update_animation(direction: Vector3) -> void:
	if anim_player == null:
		return
	if not is_on_floor():
		_play_anim(["air_jump", "jump", "Jump", "fall"])
	elif direction != Vector3.ZERO:
		_play_anim(["run", "Run", "walk", "Walk"])
	else:
		_play_anim(["idle", "Idle"])

func _play_anim(candidates: Array[String]) -> void:
	if anim_player == null:
		return
	for anim_name in candidates:
		if anim_player.has_animation(anim_name):
			if anim_player.current_animation != anim_name:
				anim_player.play(anim_name, 0.15)
			return

func _ensure_input_actions() -> void:
	var key_bindings := {
		"left": [KEY_A, KEY_LEFT],
		"right": [KEY_D, KEY_RIGHT],
		"forward": [KEY_W, KEY_UP],
		"back": [KEY_S, KEY_DOWN],
		"jump": [KEY_SPACE]
	}
	for action_name in key_bindings:
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		for keycode in key_bindings[action_name]:
			if not _action_has_key(action_name, keycode):
				var ev := InputEventKey.new()
				ev.physical_keycode = keycode
				InputMap.action_add_event(action_name, ev)

func _action_has_key(action_name: String, keycode: Key) -> bool:
	for ev in InputMap.action_get_events(action_name):
		if ev is InputEventKey and (ev.physical_keycode == keycode or ev.keycode == keycode):
			return true
	return false

func _find_model_node() -> Node3D:
	if has_node("body"):
		return get_node("body") as Node3D
	if has_node("mannequiny-0_4_0"):
		return get_node("mannequiny-0_4_0") as Node3D
	return null

func _find_animation_player() -> AnimationPlayer:
	if model != null and model.has_node("AnimationPlayer"):
		return model.get_node("AnimationPlayer") as AnimationPlayer
	return find_child("AnimationPlayer", true, false) as AnimationPlayer
