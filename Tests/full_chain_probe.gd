extends Node
## full_chain_probe —— 全链路自动化探针（m177 作者令：模拟用户点按钮完成完整玩法链）
## 链：新建章节（两入口）→角色拖入（同名实例化 ABCA）→片段挂载→删实例随删片段
## →编辑器工作集状态断言→ChapterFlow 实际运行（出场/搭载/入场到点发射计数）
## →预览调度对照。全部走按钮所连的同一处理函数（非旁路造数据）。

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
	cf.char_entered.connect(func(nm: String, _p: Vector2): entered.append(nm))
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

	print("FC_FAIL: 共 %d" % _fails) if _fails > 0 else print("FC_OK")
	ed2.queue_free()
	get_tree().quit()
