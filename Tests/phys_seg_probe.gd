extends Node
## phys_seg_probe —— 920 弹真实场面 phys 分段表（手动只跑指定段）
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
	var en = arena.enemy_leader
	arena.bullet_suppress_at = 999999
	var shots := 0
	while arena.bullets.size() < 900 and shots < 200:
		arena._on_fire(null, arena._find_event("demo_aimed"), {})
		shots += 1
		if shots % 6 == 0:
			for fr in 6:
				arena._physics_process(1.0 / 60.0)
	print("在场=", arena.bullets.size())
	var N := 60
	## 段1: 全链
	var t := Time.get_ticks_usec()
	for i in N:
		arena._physics_process(1.0 / 60.0)
	print("全链=%.2fms/帧" % ((Time.get_ticks_usec() - t) / float(N) / 1000.0))
	## 段2: 只 _bullet_updates（dt=1.0 战场帧）
	if arena.has_method("_bullet_updates"):
		t = Time.get_ticks_usec()
		for i in N:
			arena._bullet_updates(1.0)
		print("_bullet_updates=%.2fms/帧" % ((Time.get_ticks_usec() - t) / float(N) / 1000.0))
	## 段3: 只命中段（_resolve_hits 同名）
	for m in ["_resolve_hits", "_resolve_nodesb_clash", "_heatmap_tick", "_priv_shooters_tick", "_cannon_tick"]:
		if not arena.has_method(m):
			continue
		t = Time.get_ticks_usec()
		for i in N:
			arena.call(m)
		print("%s=%.2fms/帧" % [m, (Time.get_ticks_usec() - t) / float(N) / 1000.0])
	get_tree().quit(0)
