extends Node
## m172_track_probe —— 多角色轨道复现（作者反馈"添加多个角色时轨道仍然唯一，导致多个角色重复"取证）

func _ready() -> void:
	var tl: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/timeline_canvas.gd")
	var c: Control = tl.new()
	add_child(c)
	c.clip_lengths = {"clip_a": 40, "clip_b": 30}
	var rows := [{
		"id": "ch1", "name": "测试章", "order": "1",
		"chars": "boss_jike:0:600:200,90:stay;Marisa:30:500:100,100:stay",
		"chara_clips": "boss_jike:clip_a@60:80;Marisa:clip_b@120",
		"entrance_clips": "clip_a@0;clip_b@200",
	}]
	c.set_rows(rows)
	print("M172 vrows=", c._vrows.size(), " detail=", JSON.stringify(c._vrows))
	# 手动触发一次绘制以填充交互矩形（_draw 由渲染循环驱动——headless 下手动算一次）
	print("M172 ch_bars_len_before_draw=", c._ch_bars.size())
	c.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	print("M172 ch_bars=", c._ch_bars.size(), " cc_rects=", c._cc_rects.size(), " clip_rects=", c._clip_rects.size())
	for b in c._ch_bars:
		print("M172 bar ", b["name"], " seg_i=", b["seg_i"], " enter=", b["enter"], " rect=", b["rect"])
	for cr in c._cc_rects:
		print("M172 cclip ", cr["chara"], "<-", cr["clip"], "@", cr["tick"], " rect=", cr["rect"])
	print("M172_PROBE_OK" if (c._vrows.size() == 6 and c._ch_bars.size() == 2 and c._cc_rects.size() == 0) else "M172_PROBE_FAIL")
	## 展开态：boss_jike 片段子轨出现
	c._expanded["boss_jike"] = true
	c.set_rows(rows)
	c.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	print("M172 exp vrows=", c._vrows.size(), " cc_rects=", c._cc_rects.size())
	print("M172_EXP_OK" if (c._vrows.size() == 7 and c._cc_rects.size() == 1) else "M172_EXP_FAIL")
	## 内容驱动章长：无定值 600 上限——章 dur=内容终点的实测
	var dur1: int = c._est_dur(rows[0])
	print("M172 dur=", dur1, " (moves@180+120=300/entrance@200+40+30=270/chars exit 600/chara_clips@60+80+60=200)")
	print("M172_DUR_OK" if dur1 == 600 else "M172_DUR_FAIL")
	## 空章=最小可视宽 240
	var dur0: int = c._est_dur({"id": "empty", "name": "空章", "order": "2"})
	print("M172 empty dur=", dur0)
	print("M172_EMPTY_OK" if dur0 == 240 else "M172_EMPTY_FAIL")
	get_tree().quit()
