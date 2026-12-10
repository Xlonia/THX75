extends Node
## full_chain_probe —— 全链路自动化探针（m177 作者令：模拟用户点按钮完成完整玩法链）
## 链：新建章节（两入口）→角色拖入（同名实例化 ABCA）→片段挂载→删实例随删片段
## →编辑器工作集状态断言→ChapterFlow 实际运行（出场/搭载/入场到点发射计数）
## →预览调度对照→⑧运动轨⤓落地本章 moves（积分/工作集/M-06——m178 B4b）。
## 全部走按钮所连的同一处理函数（非旁路造数据）。

var _fails := 0

func _ck(cond: bool, tag: String) -> void:
	if not cond:
		_fails += 1
		print("FC_FAIL: " + tag)

func _ready() -> void:
	var ed: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd")
	if ed == null or not (ed as GDScript).can_instantiate():
		print("FC_FAIL: 编辑器不可实例化")
		get_tree().quit()
		return
	var ed2 = ed.new()
	add_child(ed2)
	ed2._on_ws_selected("chara")
	ed2._on_ws_selected("chapter")

	## ①新建章节（时间轴入口=统一出口）
	var before: int = ed2._ch_rows.size()
	ed2._tl_add_chapter()
	_ck(ed2._ch_rows.size() == before + 1, "1 新建章节未增长")
	var rid1: String = str(ed2._ch_rows[ed2._ch_rows.size() - 1].get("id", ""))

	## ②再建一章（章节数据页入口=同一出口）+唯一 id
	ed2._ch_create_now()
	var rid2: String = str(ed2._ch_rows[ed2._ch_rows.size() - 1].get("id", ""))
	_ck(rid1 != rid2, "2 章节 id 撞车（%s/%s）" % [rid1, rid2])

	## ③角色拖入（时间轴落点处理函数）——同名两实例=ABCA 行序
	var ri1: int = ed2._ch_rows.size() - 2
	ed2._tl_on_chara_dropped(ri1, "MarisaA", 0)
	ed2._tl_on_chara_dropped(ri1, "MarisaA", 100)
	var chars_cell: String = String(ed2._ch_rows[ri1].get("chars", ""))
	_ck("MarisaA:" in chars_cell and "MarisaA#2:" in chars_cell, "3 同名实例标缺失（%s）" % chars_cell)
	_ck(ed2._tl_canvas._row_order.has("MarisaA") and ed2._tl_canvas._row_order.has("MarisaA#2"), "3b 行序缺实例行")

	## ④片段挂载到 #2 实例（拖到角色行的落点处理）
	ed2._tl_on_chara_clip_dropped(ri1, "MarisaA#2", "clip_jike_test", 60)
	var cc_cell: String = String(ed2._ch_rows[ri1].get("chara_clips", ""))
	_ck("MarisaA#2:clip_jike_test@60" in cc_cell, "4 搭载缺失（%s）" % cc_cell)

	## ⑤删 #1 实例（🗑 路径：画布点选态+删按钮处理）——其片段随删·#2 片段保留
	ed2._tl_canvas._ch_sel_ri = ri1
	ed2._tl_canvas._ch_sel_seg = 0
	ed2._tl_canvas._ch_sel_name = "MarisaA"
	ed2._tl_del_sel_clip()
	var chars2: String = String(ed2._ch_rows[ri1].get("chars", ""))
	var cc2: String = String(ed2._ch_rows[ri1].get("chara_clips", ""))
	_ck("MarisaA#2" in chars2 and "MarisaA:" not in chars2, "5 删实例未生效（%s）" % chars2)
	_ck("MarisaA#2:clip_jike_test" in cc2, "5b #2 片段误删（%s）" % cc2)

	## ⑥内核实跑：出场→搭载到点→入场发射（同一 flow 引擎=实机消费者）
	ChapterData.clear()
	var rows := [ed2._ch_rows[ri1].duplicate()]
	rows[0]["order"] = "1"
	rows[0]["transition"] = "next"
	var cf: ChapterFlow = ChapterFlow.new()
	add_child(cf)
	var entered: Array = []
	var clips_due: Array = []
	cf.char_entered.connect(func(nm: String, _p: Vector2, _e: Dictionary): entered.append(nm))
	cf.char_clip_due.connect(func(nm: String, cn: String, _t: int, _l: int): clips_due.append(nm + ":" + cn))
	cf.start_rows(rows)
	var have_clip := false
	for c in GameGlobals.editor_clips:
		if str(c.clip_name) == "clip_jike_test":
			have_clip = true
	if not have_clip:
		var cdx := ClipData.new()
		cdx.clip_name = "clip_jike_test"
		cdx.end_tick = 30
		cdx.ticks = {0: ["demo_aimed"]}
		THXKit.clips["clip_jike_test"] = cdx
	for f in 700:
		cf.tick()
	_ck(entered.has("MarisaA#2") and not entered.has("MarisaA"), "6a 删#1后仅 #2 应出场（%s）" % str(entered))
	_ck(clips_due.has("MarisaA#2:clip_jike_test"), "6b #2 搭载到点缺失（%s）" % str(clips_due))

	## ⑦预览调度对照（同一数据→预览 _sched 数=入场+搭载条目）
	var cp_cls: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/chapter_preview.gd")
	var cp = cp_cls.new()
	add_child(cp)
	cp.rows = rows
	cp.cur_ri = 0
	cp.setup(rows, 0, {"clip_jike_test": 30})
	cp.restart_from(0) ## _ready 时 rows 未设——setup 后重入调度
	_ck(cp._sched.size() >= 1, "7 预览调度为空（sched=%d ch=%s 入口=%s rows=%d）" % [cp._sched.size(), str(cp._active_ch_id), String(rows[0].get("entrance_clips", "")) + "|" + String(rows[0].get("chara_clips", "")), cp.rows.size()])
	if cp.flow != null:
		cp.queue_free()

	## ⑧【m178 B4b】运动轨⤓落地本章 moves（D-06"两张皮"根治）——积分+工作集+M-06
	var mp = ed2._motion_panel
	_ck(mp != null, "8 位置页运动面板未挂")
	if mp != null:
		## 内存工作集优先（口径45）：无文件的运动入 _ws 即可编辑/积分/预览
		var md_cls8: GDScript = load(THXKit.kpath("res://addons/thx_gamekit/core/flow/motion_data.gd"))
		var md8 = md_cls8.new()
		md8.name = "ws_probe_motion"
		md8.x = "1" ## 1 px/帧（恒速——积分关键帧链应逐位复现）
		mp._ws["ws_probe_motion"] = md8
		_ck(mp._load_motion("ws_probe_motion") != null, "8a0 工作集未优先（无文件运动不可读）")
		mp.chara_name = "MarisaA"
		mp.entries = [{"name": "ws_probe_motion", "tick": 0}, {"name": "ws_probe_motion", "tick": 100}]
		var kfs: Array = mp.integrate_track(Vector2(100, 100))
		_ck(kfs.size() == 3, "8a 积分关键帧数=%d（期望 3：段界+段界+尾）" % kfs.size())
		var endp: Vector2 = kfs[kfs.size() - 1]["pos"] if kfs.size() > 0 else Vector2.ZERO
		_ck(absf(endp.x - 500.0) < 0.01 and absf(endp.y - 100.0) < 0.01, "8b 速度未积分（尾=(%.1f,%.1f) 期望 (500,100)——1px/帧×(100+300)）" % [endp.x, endp.y])
		## ⤓落地（按钮所连 _motion_land_to_chapter——_trig_sel=右坞共用选章）
		## 出场锚点=本章 chars 该角色（base）出场位——先定为已知 (100,100)
		ed2._ch_rows[ri1]["chars"] = "MarisaA#2:0:-1:100,100:stay"
		ed2._trig_sel = ri1
		ed2._motion_land_to_chapter()
		var mv_cell: String = String(ed2._ch_rows[ri1].get("moves", ""))
		_ck("MarisaA@0:100.0,100.0" in mv_cell and "MarisaA@400:500.0,100.0" in mv_cell, "8c moves 落地缺失（%s）" % mv_cell)
		## 重落地幂等：本角色旧键替换不翻倍
		ed2._motion_land_to_chapter()
		var mv_cell2: String = String(ed2._ch_rows[ri1].get("moves", ""))
		_ck(mv_cell2.count("MarisaA@0:") == 1, "8d 重落地未幂等（%s）" % mv_cell2)
		## M-06：不在 characters.csv 的角色写轨=响亮失败返回 false（不炸）
		mp.chara_name = "ProbeGhost"
		mp.entries = [{"name": "ws_probe_motion", "tick": 0}]
		## 【m185】保存=资源库轨资产（不再依赖 characters.csv 在册——杂兵同样可存）
		_ck(mp._save_track() == true, "8e m185 杂兵轨资产保存应成功")
		var fc_mt := DirAccess.open(ContentFS.content_root().path_join("gameAssetBase/chara/motion_track"))
		if fc_mt != null and fc_mt.file_exists("ProbeGhost.thx"):
			fc_mt.remove("ProbeGhost.thx") ## 探针零污染还原

	print("FC_FAIL: 共 %d" % _fails) if _fails > 0 else print("FC_OK")
	ed2.queue_free()
	get_tree().quit()
