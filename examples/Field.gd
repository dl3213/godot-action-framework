extends Node2D
## Collect five beacons by passing through them during a dash.
const AQUA := Color("5af2ce")
const AMBER := Color("ffc05c")
const INK := Color("0b1727")
const LINE := Color("23374b")
const PAPER := Color("e5f1ff")
const START := Vector2(150, 270)
const POINTS := [Vector2(298, 270), Vector2(500, 160), Vector2(730, 225),
	Vector2(650, 365), Vector2(410, 380)]
const DASH_TIME := 0.145
const COOLDOWN := 0.65

var player := HitBox.new()
var clock := Cooldowns.new()
var machine := AIStateMachine.new()
var shake := CombatCamera.new()
var beacons: Array[HurtBox] = []
var facing := Vector2.RIGHT
var dash_left := 0.0
var serial := 0
var score := 0
var toast := 0.0
var burst := Vector2.ZERO
var font := ThemeDB.fallback_font

class Motion extends AIState:
	var speed: float

	func _init(value: float) -> void:
		speed = value

	func update(host: Node, dt: float) -> void:
		host.move_step(speed * dt)


func _ready() -> void:
	var camera := Camera2D.new()
	camera.position = Vector2(480, 270)
	add_child(camera)
	camera.add_child(shake)
	machine.add_state(AIStateMachine.StateType.IDLE, Motion.new(0.0))
	machine.add_state(AIStateMachine.StateType.CHASE, Motion.new(225.0))
	machine.add_state(AIStateMachine.StateType.ATTACK, Motion.new(870.0))
	add_child(machine)
	machine.set_process(false) # Drive movement on the physics clock.
	player.name = "HitArea"
	player.guard_current_shapes = true
	_place(player, START, 15.0, "player")
	player.hit_landed.connect(_collect)
	for point: Vector2 in POINTS:
		var target := HurtBox.new()
		target.name = "HurtBox"
		_place(target, point, 19.0, "enemy")
		beacons.append(target)
	reset()


func _place(area: Area2D, point: Vector2, radius: float, side: String) -> void:
	var node := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	node.shape = circle
	area.add_child(node)
	area.position = point
	CombatLayers.apply(area, side)
	add_child(area)


func reset() -> void:
	player.position = START
	facing = Vector2.RIGHT
	player.set_attack_segment(false, "")
	clock.clear()
	dash_left = 0.0
	score = 0
	toast = 0.0
	shake.clear()
	for beacon in beacons:
		beacon.clear_invincibility()
		beacon.show()
		beacon.collision_layer = CombatLayers.ENEMY_HURT
	machine.switch_state(AIStateMachine.StateType.IDLE)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and event.keycode == KEY_R:
		reset()


func start_dash() -> void:
	if clock.is_on_cooldown("dash") or score == beacons.size():
		return
	serial += 1
	dash_left = DASH_TIME
	clock.start_cooldown("dash", COOLDOWN)
	player.set_attack_segment(true, str(serial))


func _physics_process(dt: float) -> void:
	toast = maxf(0.0, toast - dt)
	if score == beacons.size():
		dash_left = 0.0
		player.set_attack_segment(false, "")
		queue_redraw()
		return
	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if dash_left <= 0.0:
		player.set_attack_segment(false, "")
		if direction != Vector2.ZERO:
			facing = direction.normalized()
		if Input.is_action_just_pressed("ui_accept"):
			start_dash()
	if dash_left > 0.0:
		machine.switch_state(AIStateMachine.StateType.ATTACK)
		machine.tick(minf(dt, dash_left))
		dash_left = maxf(0.0, dash_left - dt)
		player.sample_attack_segment()
	else:
		machine.switch_state(AIStateMachine.StateType.IDLE if direction == Vector2.ZERO else AIStateMachine.StateType.CHASE)
		machine.tick(dt)
	queue_redraw()


func move_step(distance: float) -> void:
	player.position = (player.position + facing * distance).clamp(Vector2(64, 116), Vector2(896, 425))


func _collect(target: Node, _amount: float) -> void:
	var beacon := target as HurtBox
	if not beacon or not beacon.visible:
		return
	score += 1
	burst = beacon.position
	toast = 0.32
	beacon.hide()
	beacon.set_deferred("collision_layer", 0)
	shake.begin(3, 85.0)


func label_at(point: Vector2, text: String, size: int, color: Color) -> void:
	draw_string(font, point, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _draw() -> void:
	draw_rect(Rect2(0, 0, 960, 540), INK)
	for x in range(40, 921, 40):
		draw_line(Vector2(x, 90), Vector2(x, 450), LINE)
	for y in range(90, 451, 40):
		draw_line(Vector2(40, y), Vector2(920, y), LINE)
	label_at(Vector2(40, 56), "RELAY   /   01", 25, PAPER)
	label_at(Vector2(725, 55), "BEACONS    %02d / %02d" % [score, beacons.size()], 19, AMBER)
	for beacon in beacons:
		var pos := beacon.position
		if beacon.visible:
			draw_circle(pos, 26, Color(AMBER, 0.09))
			draw_arc(pos, 19, 0, TAU, 48, AMBER, 2, true)
			draw_set_transform(pos, PI / 4)
			draw_rect(Rect2(-6, -6, 12, 12), AMBER)
			draw_set_transform(Vector2.ZERO)
		else:
			draw_circle(pos, 4, LINE)
	if toast > 0:
		draw_arc(burst, 64 - toast * 130, 0, TAU, 48, Color(AMBER, toast / 0.32), 3, true)
	var p := player.position
	if dash_left > 0:
		draw_line(p, p - facing * 75, Color(AQUA, 0.35), 18, true)
	draw_circle(p, 15, AQUA)
	draw_set_transform(p, facing.angle())
	draw_colored_polygon(PackedVector2Array([Vector2(10, 0), Vector2(-5, -7), Vector2(-5, 7)]), INK)
	draw_set_transform(Vector2.ZERO)
	label_at(Vector2(40, 503), "Arrows   Move       Space   Dash through beacons       R   Reset", 17, PAPER)
	draw_rect(Rect2(730, 489, 190, 8), LINE)
	draw_rect(Rect2(730, 489, 190 * (1 - clock.get_cooldown_remaining("dash") / COOLDOWN), 8), AQUA)
	if score == beacons.size():
		draw_rect(Rect2(276, 224, 408, 92), INK)
		label_at(Vector2(316, 279), "Circuit complete   /   R to replay", 21, AQUA)
