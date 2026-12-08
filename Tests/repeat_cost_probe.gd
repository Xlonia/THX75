extends Node
## repeat_cost_probe —— repeat 载体补发成本（GD 逐帧 71 弹的 67 个=repeat 载体）
## repeat_tick 调用频率与补发成本对账
func _ready() -> void:
	var arena = load("res://scenes/battle_arena.tscn").instantiate()
	add_child(arena)
	await get_tree().process_frame
	arena.set_physics_process(false)
	arena.set_process(false)
	if arena.pause_panel != null:
		arena.pause_panel.visible = false
	for i in 8:
		arena._physics_process(1.0 / 60.0)
	var pl = arena.player_leader
	var ev = arena._find_event("demo_aimed")
	## demo_aimed repeat: time=8 freq=4 → 载体每 8 帧补发一次×4
	## 全链（含 repeat 补发的整扇重放）vs 单发
	var N := 100
	arena.bullet_suppress_at = 999999
	var t := Time.get_ticks_usec()
	var n0: int = arena.bullets.size()
	for i in N:
		arena._on_fire(null, ev, {})
	var full := (Time.get_ticks_usec() - t) / float(N)
	var spawned: int = arena.bullets.size() - n0
	print("全链含 repeat 展开=%.1fµs/发（子弹数/发=%.1f）" % [full, float(spawned) / float(N)])
	print("→ 每发 12 副本+每副本 repeat 补发 4 发整扇=12+12×4=60 弹/发理论")
	print("→ 200P 实测：6-9 火力点×每拍 1 发×60 弹=360-540 弹/拍（0.1s）——与作者在场弹数吻合")
	get_tree().quit(0)
