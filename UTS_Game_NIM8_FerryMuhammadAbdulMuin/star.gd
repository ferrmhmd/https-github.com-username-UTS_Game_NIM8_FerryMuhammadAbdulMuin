class_name CollectibleStar
extends CollectibleBase

@export var jump_multiplier: float = 1.3  # +30% kekuatan lompat
@export var boost_duration: float = 5.0   # Durasi efek 5 detik
@export var respawn_delay: float = 10.0   # Muncul kembali setelah 10 detik
@export var rotate_speed: float = 2.2
@export var bob_amplitude: float = 0.12
@export var bob_speed: float = 3.0

@onready var area: Area3D = $Area3D
@onready var visual: Node3D = $StarVisual
@onready var sfx_player: AudioStreamPlayer = $SFXPlayer

var _base_y: float = 0.0
var _time_passed: float = 0.0

func _ready() -> void:
	_base_y = visual.position.y
	area.monitoring = true
	area.monitorable = true
	if not area.body_entered.is_connected(_on_body_entered):
		area.body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	if _is_collected:
		return
	_time_passed += delta
	visual.rotate_y(rotate_speed * delta)
	visual.position.y = _base_y + sin(_time_passed * bob_speed) * bob_amplitude

func _on_body_entered(body: Node3D) -> void:
	if _is_collected:
		return
	if (body.is_in_group("player") or body is CharacterBody3D) and body.has_method("activate_jump_boost"):
		_on_pickup(body)

func _apply_effect(player: Node3D) -> void:
	player.activate_jump_boost(jump_multiplier, boost_duration)
	collected.emit("jump_boost", boost_duration)

	# Sembunyikan bintang dan nonaktifkan kolisi sementara
	visual.visible = false
	area.set_deferred("monitoring", false)
	area.set_deferred("monitorable", false)

	if sfx_player != null and sfx_player.stream != null:
		sfx_player.play()

	# Tunggu 10 detik lalu munculkan kembali bintangnya
	await get_tree().create_timer(respawn_delay).timeout
	_respawn()

func _respawn() -> void:
	_is_collected = false
	visual.visible = true
	area.monitoring = true
	area.monitorable = true
