extends SceneTree

var failures := 0
var checks := 0


func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(description)


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var hit := HitBox.new()
	var target := HurtBox.new()
	check(not hit.accept_segment_hit(target), "Closed segments reject contacts")
	hit.set_attack_segment(true, "first")
	check(hit.accept_segment_hit(target), "First contact")
	check(not hit.accept_segment_hit(target), "Duplicate contact")
	var other := HitBox.new()
	other.set_attack_segment(true, "first")
	other.share_current_segment(hit)
	check(not other.accept_segment_hit(target), "Shared segment deduplication")
	hit.set_attack_segment(true, "next")
	check(hit.accept_segment_hit(target), "Fresh segment")
	check(not other.accept_segment_hit(target), "Old segment stays independent")
	hit.free()
	other.free()
	target.free()

	var scene := load("res://examples/Field.tscn") as PackedScene
	var field = scene.instantiate()
	root.add_child(field)
	await physics_frame
	await physics_frame
	check(field.score == 0, "Initial score")
	check(field.beacons.size() == 5, "Beacon count")
	check(field.player.collision_mask == CombatLayers.ENEMY_HURT, "Layer assignment")
	field.start_dash()
	field.start_dash()
	check(field.serial == 1, "Cooldown blocks repeated input")
	for frame in 16:
		await physics_frame
	check(field.score == 1, "First dash collects exactly one beacon")
	check(field.machine.get_current_type() == AIStateMachine.StateType.IDLE, "Returns to idle")
	for i in range(1, 5):
		field.clock.clear()
		field.player.position = field.beacons[i].position - Vector2(80, 0)
		field.start_dash()
		for frame in 16:
			await physics_frame
	check(field.score == 5, "Complete the circuit")
	field.reset()
	await physics_frame
	check(field.score == 0 and field.beacons[0].visible, "Restore beacons")
	check(not field.clock.is_on_cooldown("dash"), "Clear cooldown")
	check(field.shake.camera.offset == Vector2.ZERO, "Restore camera")
	print("Relay checks: %d, failures: %d" % [checks, failures])
	quit(1 if failures > 0 else 0)
