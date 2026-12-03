extends Node
## =============================================================
## chapter_preview_probe —— A7 v2.2 专项验证探针（P1-P8 全链断言）
## 验证：kpath 加载 / 选定章对齐 / 快照缓存(相对火力点+随机冻结+零重建) /
## 多片段并发无清场 / 宿主信号全消费 / 角色出场与 moves 插值 /
## 锚点全过期裁剪+进行中瞬时还原 / 性能耗时。
## =============================================================
func _ready() -> void:
	print("=== A7 CHAPTER_PREVIEW_PROBE v2.2 START ===")
	var fails := 0
	var cd := ClipData.new()
	cd.clip_name = "probe_jike_clip"
	cd.length_ticks = 20
	cd.end_tick = 20
	cd.ticks = {0: ["demo_aimed"], 5: ["demo_aimed"]}
	GameGlobals.editor_clips.append(cd)

	## --- P3 前置：快照采样+确定性随机冻结验证 ---
	var ev_fn := func(nm: String) -> DanmakuEventData:
		var e: DanmakuEventData = GameGlobals.get_event(nm)
		return e if e != null else THXKit.get_event(nm)
	var t_snap0 := Time.get_ticks_usec()
	var s_a: Dictionary = cd.ensure_snap(ev_fn)
	var snap_build_us := Time.get_ticks_usec() - t_snap0
	var exp_f: int = int(s_a.get("expire_frame", 0))
	var f_map_a: Dictionary = s_a.get("frames", {}) as Dictionary
	var peak_a: int = int(s_a.get("bullet_peak", 0))
	print("[P3-SNAP] build=%dus expire_frame=%d frames=%d peak=%d" % [snap_build_us, exp_f, f_map_a.size(), peak_a])
	if exp_f <= 0 or f_map_a.is_empty() or peak_a <= 0:
		fails += 1
		print("PROBE_FAIL: P3a 快照采样为空")
	## 同 snap_ver 下手动清空再重建，应得到完全一致的首活跃帧相对坐标（随机冻结）
	var first_k: int = int(f_map_a.keys()[0]) if not f_map_a.is_empty() else 0
	var first_rel_a: Vector2 = ((f_map_a[first_k] as Array)[0] as Dictionary).get("rel", Vector2.ZERO) if f_map_a.has(first_k) else Vector2.ZERO
	cd.snap = {}
	var s_b: Dictionary = cd.ensure_snap(ev_fn)
	var f_map_b: Dictionary = s_b.get("frames", {}) as Dictionary
	var first_rel_b: Vector2 = ((f_map_b[first_k] as Array)[0] as Dictionary).get("rel", Vector2.ZERO) if f_map_b.has(first_k) else Vector2.ZERO
	if first_rel_a.distance_to(first_rel_b) > 0.001:
		fails += 1
		print("PROBE_FAIL: P3b 随机变量未冻结 rel_a=%s rel_b=%s" % [str(first_rel_a), str(first_rel_b)])
	## 命中缓存验证（不重建）
	var t_hit0 := Time.get_ticks_usec()
	cd.ensure_snap(ev_fn)
	var hit_us := Time.get_ticks_usec() - t_hit0
	print("[P3-CACHE-HIT] hit=%dus" % hit_us)
	if hit_us > 1000:
		fails += 1
		print("PROBE_FAIL: P3d 快照缓存未命中 hit=%dus" % hit_us)
	var snap_ver_before: int = cd.snap_ver

	## 构造两章链（验证 cur_ri=1 对齐 ch_jike + chars/moves + triggers）
	var rows := [
		{
			"id": "ch_first", "name": "首章", "order": "1", "transition": "next",
			"loop": "flow", "entrance_clips": "probe_jike_clip@10",
			"chars": "Reimu:0:300:200,80:stay",
			"moves": "Reimu@60:120,100",
			"local_triggers": "starter:toast(首章启动)"
		},
		{
			"id": "ch_jike", "name": "自机狙测试章", "order": "2", "transition": "next",
			"loop": "flow", "entrance_clips": "probe_jike_clip@30;probe_jike_clip@150",
			"chars": "Marisa:5:500:200,90:stay;Sanae:40:180:100,120:stay",
			"moves": "Marisa@60:140,110;Marisa@120:260,110|200,60",
			"local_triggers": "starter:toast(二章启动);threshold:chaptertime>>=90=toast(90帧触发);threshold:chaptertime>>=100=playclips(probe_jike_clip)"
		}
	]
	var lengths := {"probe_jike_clip": 20}

	var cp_cls: GDScript = load(THXKit.kpath("res://addons/thx_gamekit/editor/ui_v2/chapter_preview.gd"))
	if cp_cls == null:
		print("PROBE_FAIL: 无法加载 chapter_preview.gd")
		get_tree().quit()
		return

	## --- 场景 1：预览第 2 章（cur_ri=1，start=0），追踪 240 帧 ---
	var cp: Node2D = cp_cls.new()
	cp.setup(rows, 1, lengths, 0)
	add_child(cp)
	await get_tree().process_frame
	## P1 路径加载与舞台内嵌
	if cp.stage == null or cp.flow == null:
		fails += 1
		print("PROBE_FAIL: P1 stage=%s flow=%s" % [str(cp.stage != null), str(cp.flow != null)])
	elif not bool(cp.stage.get("embedded_mode")) or cp.stage.position != Vector2(10.0, 36.0):
		fails += 1
		print("PROBE_FAIL: P1b stage 被 _adapt 覆写 pos=%s" % str(cp.stage.position))
	## P2 选定章对齐（F1）
	var run_ids: Array = []
	if cp.flow != null:
		for m in (cp.flow.get("run") as Array):
			run_ids.append(str((m as Dictionary).get("id", "")))
	if run_ids.is_empty() or run_ids[0] != "ch_jike":
		fails += 1
		print("PROBE_FAIL: P2 flow 未对齐选定章 run=%s" % str(run_ids))
	print("[S1-INIT] run=%s lt=%d snap_ver=%d" % [str(run_ids), cp.lt, cd.snap_ver])

	var max_bullets := 0
	var seen_op_playclips := false
	var seen_toast_start := false
	var seen_toast_90 := false
	var marisa_pos_at_10 := Vector2.ZERO
	var marisa_pos_at_120 := Vector2.ZERO
	var sanae_active_at_60 := false
	var sanae_active_at_200 := true
	var t_sim0 := Time.get_ticks_usec()
	for f in 240:
		cp._physics_process(1.0 / 60.0)
		var bcnt: int = cp.stage.snap_bullets.size() if cp.stage != null else 0
		if bcnt > max_bullets:
			max_bullets = bcnt
		if cp.lt == 10 and cp._chars.has("Marisa"):
			marisa_pos_at_10 = (cp._chars["Marisa"] as Dictionary)["pos"] as Vector2
		if cp.lt == 120 and cp._chars.has("Marisa"):
			marisa_pos_at_120 = (cp._chars["Marisa"] as Dictionary)["pos"] as Vector2
		if cp.lt == 60 and cp._chars.has("Sanae"):
			sanae_active_at_60 = bool((cp._chars["Sanae"] as Dictionary).get("active", false))
		if cp.lt == 200 and cp._chars.has("Sanae"):
			sanae_active_at_200 = bool((cp._chars["Sanae"] as Dictionary).get("active", false))
	var sim_240_us := Time.get_ticks_usec() - t_sim0
	var avg_frame_ms := (float(sim_240_us) / 240.0) / 1000.0
	for lg0 in cp._op_log:
		var lg: Dictionary = lg0 as Dictionary
		if str(lg["op"]) == "toast" and str(lg["arg"]).contains("二章启动"):
			seen_toast_start = true
		if str(lg["op"]) == "toast" and str(lg["arg"]).contains("90帧触发"):
			seen_toast_90 = true
		if str(lg["op"]) == "playclips":
			seen_op_playclips = true
	var fired_n := 0
	for s in cp._sched:
		if bool((s as Dictionary).get("fired", false)):
			fired_n += 1
	print("[S1-240f] fired=%d/%d max_bullets=%d avg=%.3fms ops=%d marisa:%s->%s sanae(60/200)=%s/%s" % [
		fired_n, cp._sched.size(), max_bullets, avg_frame_ms, cp._op_log.size(),
		str(marisa_pos_at_10), str(marisa_pos_at_120), str(sanae_active_at_60), str(sanae_active_at_200)])
	## P4 多片段并发
	if fired_n < 2 or max_bullets <= 0:
		fails += 1
		print("PROBE_FAIL: P4 片段未正常发射 fired=%d max_bullets=%d" % [fired_n, max_bullets])
	## P5 宿主信号消费
	if not seen_toast_start or not seen_toast_90 or not seen_op_playclips:
		fails += 1
		print("PROBE_FAIL: P5 宿主信号漏消费 start=%s t90=%s playclips=%s" % [str(seen_toast_start), str(seen_toast_90), str(seen_op_playclips)])
	## P6 角色出场与移动插值 + 快照零重建
	if marisa_pos_at_10.distance_to(marisa_pos_at_120) < 20.0:
		fails += 1
		print("PROBE_FAIL: P6a Marisa 未按 moves 移动")
	if not sanae_active_at_60 or sanae_active_at_200:
		fails += 1
		print("PROBE_FAIL: P6b Sanae 出离场时序不对")
	if cd.snap_ver != snap_ver_before:
		fails += 1
		print("PROBE_FAIL: P3c 角色移动引发了不必要的快照重建")
	## P8 性能红线（远低于 10ms/帧）
	if avg_frame_ms > 5.0:
		fails += 1
		print("PROBE_FAIL: P8 帧耗时过高 %.3fms" % avg_frame_ms)
	cp.queue_free()
	await get_tree().process_frame

	## --- 场景 2：锚点定位 + 全过期时间裁剪 + 进行中弹幕瞬时还原 ---
	## 构造三片段：@0（必然已过期）、@(anchor-10)（锚点进行中）、@(anchor+40)（锚点之后）
	var anchor_test: int = exp_f + 30
	var mid_tick: int = maxi(anchor_test - mini(15, maxi(exp_f / 2, 1)), 0)
	var rows_anchor := [{
		"id": "ch_anchor", "name": "锚点测试", "order": "1", "transition": "next",
		"loop": "flow",
		"entrance_clips": "probe_jike_clip@0;probe_jike_clip@%d;probe_jike_clip@%d" % [mid_tick, anchor_test + 40],
		"chars": "Marisa:0:999:200,90:stay",
		"moves": "Marisa@%d:120,140" % anchor_test,
	}]
	var cp2: Node2D = cp_cls.new()
	cp2.setup(rows_anchor, 0, lengths, anchor_test)
	add_child(cp2)
	await get_tree().process_frame
	var pruned_0: bool = bool((cp2._sched[0] as Dictionary).get("pruned", false))
	var fired_mid: bool = bool((cp2._sched[1] as Dictionary).get("fired", false))
	var fired_future: bool = bool((cp2._sched[2] as Dictionary).get("fired", false))
	var init_bullets: int = cp2.stage.snap_bullets.size() if cp2.stage != null else 0
	var marisa_anchor_pos: Vector2 = (cp2._chars.get("Marisa", {}) as Dictionary).get("pos", Vector2.ZERO)
	print("[S2-ANCHOR %d] lt=%d pruned@0=%s active@mid=%s future_fired=%s init_bullets=%d marisa=%s" % [
		anchor_test, cp2.lt, str(pruned_0), str(fired_mid), str(fired_future), init_bullets, str(marisa_anchor_pos)])
	if not pruned_0:
		fails += 1
		print("PROBE_FAIL: P7a 已过期片段 @0 未被裁剪")
	if not fired_mid or init_bullets <= 0:
		fails += 1
		print("PROBE_FAIL: P7b 锚点进行中片段未瞬时还原 init_bullets=%d" % init_bullets)
	if fired_future:
		fails += 1
		print("PROBE_FAIL: P7c 未来片段提前触发")
	if marisa_anchor_pos.distance_to(Vector2(120, 140)) > 2.0:
		fails += 1
		print("PROBE_FAIL: P7d 锚点同步后角色位置未落到关键帧 %s" % str(marisa_anchor_pos))
	cp2.queue_free()

	GameGlobals.editor_clips.erase(cd)
	if fails == 0:
		print("A7_PROBE_OK")
	else:
		print("A7_PROBE_FAIL: 共 %d 项" % fails)
	print("=== A7 CHAPTER_PREVIEW_PROBE v2.2 END ===")
	get_tree().quit()
