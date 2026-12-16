extends Node
## =============================================================
## flow_runtime_probe —— 流程系统 F1（作者批复 20261214）断言探针（无头）
## 覆盖：预设表 g_/l_ 分级（批复 5）／留空=false（批复 1）／阈值上升沿（批复 2）/
##   图↔脚本编译往返与结构错（批复 8/10）／脚本文件库／ChapterFlow 挂载脚本运行时
##   （章节挂载+关卡挂载·预览与实机同一内核）／旧格式迁移口径／CSV 保盘上其它列。
## 跑法：Godot_console.exe --headless --path . res://Tests/flow_runtime_probe.tscn
## 自清理：探针脚本文件（__probe_*）跑完即删。
## 【m205】探针脚本目录重定向到 Tests/_tmp/frp_scripts（FlowScriptStore.dir_override——
## 不写作者真实的 gameAssetBase/scripts）；FR10=流程 F3：代码块运行时接口
## （script_runner／文本回退）+ 关卡状态 LevelState + 条件求值/循环变量代入。
## =============================================================
var _fails: PackedStringArray = []
var _log: Array = []          ## op_requested 记录 [op 文本, where]
const SANDBOX := "Tests/_tmp/frp_scripts"

func _chk(cond: bool, msg: String) -> void:
	print("FRP %s %s" % ["OK  " if cond else "FAIL", msg])
	if not cond:
		_fails.append(msg)

func _count(prefix: String) -> int:
	var n := 0
	for e in _log:
		if str(e[1]).begins_with(prefix):
			n += 1
	return n

func _wheres(where_prefix: String) -> PackedStringArray:
	var out := PackedStringArray()
	for e in _log:
		if str(e[1]).begins_with(where_prefix):
			out.append(str(e[1]))
	return out

func _ops(where_prefix: String) -> PackedStringArray:
	var out := PackedStringArray()
	for e in _log:
		if str(e[1]).begins_with(where_prefix):
			out.append(str(e[0]))
	return out

func _row(id: String, order: int, over: Dictionary = {}) -> Dictionary:
	var r := {"id": id, "name": id, "order": str(order), "transition": "next", "loop": "flow",
		"goto": "", "skip": "", "select": "", "fix": "", "music_plan": "", "music_track": "",
		"music_start": "", "entrance_clips": "", "chars": "", "local_triggers": "",
		"globe_triggers": "", "enemypcs": "", "boss_data": "", "background": "", "moves": "", "midboss": "", "scripts": ""}
	for k in over:
		r[k] = over[k]
	return r

func _mkflow() -> Node:
	var fl: Node = (load(THXKit.kpath("res://addons/thx_gamekit/core/flow/chapter_flow.gd")) as GDScript).new()
	add_child(fl)
	fl.op_requested.connect(func(op: String, _arg: String, where: String): _log.append([op, where]))
	fl.level_scripts_auto = false
	fl.level_scripts = []
	return fl

## 造一张"触发器→操作"图并落成脚本文件
func _write_script(sname: String, preset: String, t_params: Dictionary, ops: Array) -> bool:
	var sc := FlowScript.make(sname, preset, t_params, ops)
	var w: Dictionary = FlowScriptStore.write_graph(sname, FlowGraph.nodes_from_script(sc))
	return bool(w.get("ok", false))

func _cleanup() -> void:
	for nm in FlowScriptStore.list_names():
		if str(nm).begins_with("__probe_"):
			FlowScriptStore.delete(str(nm))

func _ready() -> void:
	await get_tree().process_frame
	FlowScriptStore.dir_override = SANDBOX ## 【m205 探针隔离】临时脚本写进 Tests/_tmp 沙箱
	_cleanup()
	## —— FR1 预设表（批复 5：g_ 前缀=关卡触发·l_ 前缀=本章节）——
	var names: Array = PresetTriggers.names()
	_chk(names.size() == 32, "FR1 预设共 32 个（角色 13+符卡 6+全局 8（含 stage/settle）+独有 5；实测 %d）" % names.size())
	var g_bad := PackedStringArray()
	for p in ["stage", "settle", "g_starter", "g_finner", "g_ticker", "g_next", "g_threshold", "g_feedback"]:
		if PresetTriggers.level_of(p) != PresetTriggers.LV_LEVEL:
			g_bad.append(p)
	_chk(g_bad.is_empty(), "FR1a 全局触发器（g_ 前缀+stage/settle）全部=关卡级（异常：%s）" % ("/".join(g_bad) if not g_bad.is_empty() else "无"))
	var l_bad := PackedStringArray()
	for p2 in ["l_starter", "l_finner", "l_ticker", "l_threshold", "l_feedback"]:
		if PresetTriggers.level_of(p2) != PresetTriggers.LV_CHAPTER:
			l_bad.append(p2)
	_chk(l_bad.is_empty(), "FR1b 独有触发器（l_ 前缀）全部=章节级（异常：%s）" % ("/".join(l_bad) if not l_bad.is_empty() else "无"))
	_chk(PresetTriggers.has("globe_starter") and PresetTriggers.get_preset("Globe_Starter") == PresetTriggers.get_preset("g_starter")
			and PresetTriggers.has("local_ticker") and PresetTriggers.level_of("local_ticker") == PresetTriggers.LV_CHAPTER,
		"FR1c 策划案长前缀别名 globe_/local_ 解析到同一预设")
	_chk(not PresetTriggers.has("starter") and not PresetTriggers.has("threshold"),
		"FR1d 裸名 starter/threshold 不再是预设（全局/独有必须写明前缀）")
	_chk(PresetTriggers.fire_of("l_starter") == "starter" and PresetTriggers.fire_of("g_next") == "next"
			and PresetTriggers.fire_of("movetick") == "movetick" and PresetTriggers.host_of("l_ticker") == "chapter"
			and PresetTriggers.host_of("spellstart") == "chara",
		"FR1e 触发时机键与运行域（l_starter→starter·g_next→next·角色触发器=自身名）")
	## —— FR2 文本形态（操作节点→现有执行器消费的文本）——
	_chk(FlowSignature.text_of("letenemy", ["boss()", "playclips(a);loopclips(b)"]) == "letenemy(boss()){playclips(a);loopclips(b)}",
		"FR2 letenemy 文本=op(选择器){角色操作}（实测 %s）" % FlowSignature.text_of("letenemy", ["boss()", "playclips(a)"]))
	_chk(FlowSignature.text_of("cancel", ["", ""]) == "cancel()" and FlowSignature.text_of("behaviorreset", []) == "behaviorreset()",
		"FR2a 无形参/全留空=op()（宿主只认 op(…) 形）")
	_chk(FlowSignature.text_of("damage", ["", "5"]) == "damage(,5)", "FR2b 选择器留空=逗号保留（策划案：留空默认 self）")
	_chk(FlowSignature.text_of("toast", ["你好,世界"]) == "toast(你好,世界)", "FR2c 单形参整体入括号（含逗号不拆）")
	var pt: Dictionary = FlowSignature.parse_text("letchara(player()){stop();setspeed(x,3)}")
	_chk(str(pt["op"]) == "letchara" and (pt["args"] as Array) == ["player()", "stop();setspeed(x,3)"],
		"FR2d 旧文本 parse_text：letchara 拆出选择器与操作体（实测 %s）" % str(pt))
	var pt2: Dictionary = FlowSignature.parse_text("damage(player(),5)")
	_chk(str(pt2["op"]) == "damage" and (pt2["args"] as Array) == ["player()", "5"], "FR2e 旧文本 parse_text：多形参逗号拆分")
	_chk(FlowSignature.parse_text("cancel()")["args"] == [] and str(FlowSignature.parse_text("cancel")["op"]) == "cancel",
		"FR2f 旧文本 parse_text：无形参/裸名")
	_chk(FlowSignature.text_of("cancel", ["", ""]) == "cancel()",
		"FR2g 全部形参留空=op()（实测 %s）" % FlowSignature.text_of("cancel", ["", ""]))
	## —— FR3 图↔脚本往返与结构错 ——
	var src := FlowScript.make("__probe_round", "l_threshold", {"条件": "chaptertime>=60"},
		[{"op": "toast", "args": ["到位"]}, {"op": "letenemy", "args": ["boss()", "playclips(a)"]}])
	var nodes: Array = FlowGraph.nodes_from_script(src)
	var cmp: Dictionary = FlowGraph.compile(nodes, "__probe_round")
	var back: FlowScript = cmp.get("script")
	_chk(back != null and back.to_dict() == src.to_dict(), "FR3 脚本→图→编译 往返相等（实测 %s）" % (str(back.to_dict()) if back != null else "null"))
	_chk((cmp.get("errors") as PackedStringArray).is_empty(), "FR3a 自动排版图无结构错")
	var nodes2: Array = FlowGraph.nodes_from_script(back)
	_chk(FlowGraph.semantic_digest(nodes) == FlowGraph.semantic_digest(nodes2), "FR3b 语义摘要二轮往返不变")
	_chk(str(nodes[1]["params"][0]["from"]) == "trig" and str(nodes[2]["params"][0]["from"]) == "op1",
		"FR3c 接续链=触发器→op1→op2（「接续」槽 from）")
	## 结构错：无触发器/双触发器/孤立操作/一分叉/成环
	var only_op: Array = [FlowGraph.make_node("func", Vector2.ZERO, "f1")]
	FlowGraph.set_op(only_op[0], "toast")
	_chk(str((FlowGraph.compile(only_op)["errors"] as PackedStringArray)[0]).contains("没有触发器节点"),
		"FR3d 无触发器节点=结构错（点名）")
	var two_trig: Array = [FlowGraph.make_node("trig", Vector2.ZERO, "t1"), FlowGraph.make_node("trig", Vector2.ZERO, "t2")]
	_chk((FlowGraph.compile(two_trig)["errors"] as PackedStringArray).size() == 1
			and str((FlowGraph.compile(two_trig)["errors"] as PackedStringArray)[0]).contains("只能有一个"),
		"FR3e 两个触发器节点=结构错（点名多余）")
	var t3: Dictionary = FlowGraph.make_node("trig", Vector2.ZERO, "t3")
	FlowGraph.set_preset(t3, "l_starter")
	var o3: Dictionary = FlowGraph.make_node("func", Vector2.ZERO, "o3")
	FlowGraph.set_op(o3, "toast")
	var o3b: Dictionary = FlowGraph.make_node("func", Vector2.ZERO, "o3b")
	FlowGraph.set_op(o3b, "print")
	(o3b["params"][0] as Dictionary)["from"] = "t3"
	(o3["params"][0] as Dictionary)["from"] = ""
	var orphan: Array = [t3, o3b, o3]
	var orr: PackedStringArray = FlowGraph.compile(orphan)["errors"]
	_chk(orr.size() == 1 and str(orr[0]).contains("未接入接续链"), "FR3f 操作节点未入链=结构错（实测 %s）" % "｜".join(orr))
	(o3["params"][0] as Dictionary)["from"] = "t3"
	var br: PackedStringArray = FlowGraph.compile(orphan)["errors"]
	_chk(br.size() == 1 and str(br[0]).contains("只能一对一"), "FR3g 一个出口两个下游=结构错（实测 %s）" % "｜".join(br))
	(o3b["params"][0] as Dictionary)["from"] = "o3"
	(o3["params"][0] as Dictionary)["from"] = "o3b"
	var ring: PackedStringArray = FlowGraph.compile(orphan)["errors"]
	_chk(ring.size() == 2 and str(ring[0]).contains("未接入接续链") and str(ring[1]).contains("未接入接续链"),
		"FR3h 接续一对一模型下游离环=两个操作节点都报未入链（实测 %s）" % "｜".join(ring))
	## —— FR4 文件库（一脚本一文件·图即文件）——
	_chk(FlowScriptStore.name_error("a/b") != "" and FlowScriptStore.name_error("x;y") != ""
			and FlowScriptStore.name_error("") != "" and FlowScriptStore.name_error("章首_问候-1") == "",
		"FR4 脚本名校验（路径符/分号/空=拒；字母数字下划线连字符汉字=可）")
	var w_ok := _write_script("__probe_st", "l_starter", {}, [{"op": "toast", "args": ["章首"]}])
	var w_bad: Dictionary = FlowScriptStore.write_graph("__probe_bad", only_op)
	_chk(w_ok and FlowScriptStore.exists("__probe_st") and FlowScriptStore.list_names().has("__probe_st"),
		"FR4a 写脚本文件→存在→列表可见（%s）" % FlowScriptStore.path_of("__probe_st"))
	_chk(not bool(w_bad.get("ok", false)) and not FlowScriptStore.exists("__probe_bad"),
		"FR4b 结构错拒存（文件不落盘：%s）" % str(w_bad.get("msg", "")))
	var rg: Dictionary = FlowScriptStore.read_graph("__probe_st")
	var lsc := FlowScriptStore.load_script("__probe_st")
	_chk(bool(rg.get("ok", false)) and lsc != null and lsc.trigger_preset == "l_starter" and lsc.ops.size() == 1
			and lsc.op_text(0) == "toast(章首)" and lsc.script_name == "__probe_st",
		"FR4c 读回：预设/操作/文本/脚本名（=文件名）")
	_chk(FlowScriptStore.load_script("__probe_nope") == null, "FR4d 缺文件=null")
	## —— FR5 留空=false（批复 1）——
	var blank := FlowScript.make("b", "", {}, [{"op": "toast", "args": ["x"]}])
	_chk(blank.is_blank() and blank.trigger_fire() == "" and blank.trigger_level() == PresetTriggers.LV_CHARA
			and blank.level() == PresetTriggers.LV_CHARA, "FR5 触发器节点留空=false：无触发时机·等级按角色级")
	_chk(blank.warnings().size() >= 1 and str(blank.warnings()[0]).contains("不会触发"), "FR5a 留空=提醒（琥珀）点名不会触发")
	_chk(blank.mount_allowed("chara") and blank.mount_allowed("chapter") and blank.mount_allowed("level"),
		"FR5b 留空脚本不构成越界（等级由操作节点决定）")
	var miss := FlowScript.make("m", "l_threshold", {}, [{"op": "toast", "args": [""]}])
	_chk(miss.errors().size() == 2 and str(miss.errors()[0]).contains("条件") and str(miss.errors()[1]).contains("文本"),
		"FR5c 必填形参未填=错误（红）点名参数（实测 %d 条：%s）" % [miss.errors().size(), "｜".join(miss.errors())])
	var opt_ok := FlowScript.make("o", "l_starter", {}, [{"op": "cancel", "args": ["", ""]}, {"op": "reflex", "args": [""]}])
	_chk(opt_ok.errors().is_empty(), "FR5d 可留空形参（opt）留空不算错")
	_chk(FlowScript.make("u", "g_starter", {}, [{"op": "dialog", "args": ["", ""]}]).mount_allowed("chapter") == false
			and FlowScript.make("u2", "l_starter", {}, [{"op": "dialog", "args": ["", ""]}]).mount_allowed("chapter")
			and FlowScript.make("u3", "l_starter", {}, [{"op": "dialog", "args": ["", ""]}]).mount_allowed("field") == false,
		"FR5e 等级规则：g_starter 不挂章节（批复 3）·l_starter+dialog 可挂章节（例外只放行操作）·场地不放行关卡操作（批复 4）")
	## =============================================================
	## FR6 运行时：章节挂载
	## =============================================================
	BehaviorScore.clear()
	BehaviorScore._scores.clear()
	BehaviorScore._display.clear()
	_write_script("__probe_st", "l_starter", {}, [{"op": "toast", "args": ["章首"]}])
	_write_script("__probe_tk", "l_ticker", {}, [{"op": "toast", "args": ["每拍"]}])
	_write_script("__probe_thr", "l_threshold", {"条件": "graze>=3"}, [{"op": "toast", "args": ["阈值到达"]}])
	_write_script("__probe_fb", "l_feedback", {"事件": "miss"}, [{"op": "toast", "args": ["被弹了"]}])
	_write_script("__probe_blank", "", {}, [{"op": "toast", "args": ["不该出现"]}])
	_write_script("__probe_fin", "l_finner", {}, [{"op": "toast", "args": ["章末"]}])
	_write_script("__probe_lg", "g_starter", {}, [{"op": "toast", "args": ["越界不该出现"]}])
	var rows: Array = [
		_row("c1", 1, {"scripts": "__probe_st;__probe_tk;__probe_thr;__probe_fb;__probe_blank;__probe_lg;__probe_fin",
			"local_triggers": "threshold:chaptertime>=2=toast(旧阈值);feedback:miss=toast(旧反馈)"}),
		_row("c2", 2, {"transition": "continue"}),
	]
	var fl := _mkflow()
	_log.clear()
	fl.start_rows(rows.duplicate(true))
	_chk(_ops("script:__probe_st:").size() == 1, "FR6 l_starter：章节开始时执行一次（实测 %d）" % _ops("script:__probe_st:").size())
	_chk(_count("script:__probe_lg:") == 0 and _count("script:__probe_blank:") == 0,
		"FR6a 关卡级触发器挂章节=运行期不执行；留空触发器=永不触发")
	for i in 5:
		fl.tick()
	_chk(_count("script:__probe_tk:") == 5, "FR6b l_ticker：每拍一次（5 拍=%d）" % _count("script:__probe_tk:"))
	## 阈值上升沿（批复 2）：graze 0→5 到达一次；持续≥3 不再触发；回落→再到达再触发
	BehaviorScore.add("graze", 5)
	fl.tick()
	fl.tick()
	fl.tick()
	_chk(_count("script:__probe_thr:threshold") == 1, "FR6c l_threshold：到达阈值的那一次触发（持续为真 3 拍仍=1；实测 %d）" % _count("script:__probe_thr:threshold"))
	BehaviorScore.behavior_reset()
	fl.tick()
	BehaviorScore.add("graze", 6)
	fl.tick()
	_chk(_count("script:__probe_thr:threshold") == 2, "FR6d 回落后再次到达=再触发一次（实测 %d）" % _count("script:__probe_thr:threshold"))
	## 旧格式阈值同口径（实机/预览/新脚本/旧文本四者同一实现）
	_chk(_count("threshold") == 1 and _ops("threshold") == PackedStringArray(["toast(旧阈值)"]),
		"FR6e 旧格式文本阈值=上升沿一次（chaptertime>=2 持续为真；实测 %d 次）" % _count("threshold"))
	## 反馈：同一事件被旧格式+脚本同时监听——两者都要触发（旧实现互相吞沿）
	BehaviorScore.add("miss", 1)
	fl.tick()
	fl.tick()
	_chk(_count("script:__probe_fb:") == 1 and _count("feedback:miss") == 1,
		"FR6f l_feedback：上个事件帧发生=触发一次；旧格式同事件触发器同拍各触发一次（脚本 %d/旧 %d）" % [
			_count("script:__probe_fb:"), _count("feedback:miss")])
	_chk(_wheres("script:__probe_st:") == PackedStringArray(["script:__probe_st:starter"]),
		"FR6g where 标记形=script:<脚本名>:<时机>（实测 %s）" % str(_wheres("script:__probe_st:")))
	fl.trigged()
	_chk(_count("script:__probe_fin:finner") == 1, "FR6h l_finner：章节结束时执行一次")
	fl.trigged()
	fl.trigged()
	fl.queue_free()
	## =============================================================
	## FR7 运行时：关卡挂载（并列成员不重复·stage/settle/next）
	## =============================================================
	BehaviorScore.clear()
	_write_script("__probe_gst", "g_starter", {}, [{"op": "toast", "args": ["全局章首"]}])
	_write_script("__probe_gtk", "g_ticker", {}, [{"op": "toast", "args": ["全局每拍"]}])
	_write_script("__probe_stage", "stage", {}, [{"op": "toast", "args": ["关卡开始"]}])
	_write_script("__probe_settle", "settle", {}, [{"op": "toast", "args": ["关卡结束"]}])
	_write_script("__probe_gnext", "g_next", {}, [{"op": "toast", "args": ["next 转场"]}])
	var rows2: Array = [
		_row("a", 1, {"fix": "1", "transition": "next"}),
		_row("b", 1, {"fix": "1", "transition": "next"}),
		_row("c", 2, {"transition": "continue"}),
	]
	var fl2 := _mkflow()
	fl2.level_scripts = ["__probe_gst", "__probe_gtk", "__probe_stage", "__probe_settle", "__probe_gnext"]
	_log.clear()
	fl2.start_rows(rows2.duplicate(true))
	fl2.tick()
	fl2.tick()
	_chk(_count("script:__probe_gtk:") == 2, "FR7 g_ticker：每拍一次（并列两章不重复；2 拍=%d）" % _count("script:__probe_gtk:"))
	fl2.trigged() ## a/b 同序并列块结束（next 转场）→ c
	var n_next := _count("script:__probe_gnext:")
	fl2.trigged() ## c 结束 → the_fin
	_chk(n_next == 2, "FR7a g_next：每个章节进入 next 转场各一次（并列块两成员皆 next=2，与旧格式 globe 同径；实测 %d 次）" % n_next)
	_chk(_count("script:__probe_stage:stage") == 1 and _count("script:__probe_settle:settle") == 1,
		"FR7b stage 关卡开始一次 / settle 关卡结束一次（%d/%d）" % [_count("script:__probe_stage:"), _count("script:__probe_settle:")])
	_chk(_count("script:__probe_gst:starter") == 3, "FR7c g_starter：每个章节开始各一次（a/b 并列各算一章+c=3；实测 %d）" % _count("script:__probe_gst:starter"))
	fl2.queue_free()
	## 运行期越界（文件日后被改越界）
	_write_script("__probe_ch_stage", "g_starter", {}, [{"op": "toast", "args": ["不该出现"]}])
	var fl3 := _mkflow()
	fl3.start_rows([_row("z", 1, {"scripts": "__probe_ch_stage"})])
	_log.clear()
	fl3.tick()
	_chk(_count("script:__probe_ch_stage:") == 0, "FR7d 关卡级触发器脚本挂在章节上=运行期不执行")
	_write_script("__probe_ch_dlg", "l_starter", {}, [{"op": "dialog", "args": ["", ""]}])
	var fl4 := _mkflow()
	fl4.start_rows([_row("z", 1, {"scripts": "__probe_ch_dlg"})])
	_chk(_ops("script:__probe_ch_dlg:starter") == PackedStringArray(["dialog()"]),
		"FR7e 章节+关卡操作（dialog 未登记形参=单参数框）：例外放行·文本形态发给宿主（实测 %s）" % str(_ops("script:__probe_ch_dlg:")))
	fl3.queue_free()
	fl4.queue_free()
	## —— FR8 CSV 存盘保盘上其它列（music_dur）+ scripts 列 ——
	var tmp := "res://Tests/_flow_probe_tmp.csv"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	f.store_string("id,name,order,music_dur\nz1,Z,1,120\n")
	f.close()
	var err: String = ChapterData.save_csv_rows([_row("z1", 1, {"name": "Z", "music_dur": "120", "scripts": "a;b"})], tmp)
	var back_rows := ChapterData.csv_rows(tmp)
	_chk(err == "" and back_rows.size() == 1 and str(back_rows[0].get("music_dur", "")) == "120"
			and str(back_rows[0].get("scripts", "")) == "a;b",
		"FR8 存盘保留盘上多出的列（music_dur）并写入 scripts（实测 music_dur=%s scripts=%s）" % [
			str(back_rows[0].get("music_dur", "缺")) if not back_rows.is_empty() else "-", str(back_rows[0].get("scripts", "缺")) if not back_rows.is_empty() else "-"])
	_chk(ChapterData.COLUMNS.has("scripts"), "FR8a COLUMNS 含 scripts")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
	## —— FR9 旧格式迁移口径（章节文本触发器→脚本预设名）——
	## local:starter→l_starter；globe:next→g_next；无类型前缀=ticker 兜底→l_ticker/g_ticker
	var tr: Array = ChapterData.parse_triggers("threshold:chaptertime>=60=toast(到位)")
	_chk(tr.size() == 1 and str(tr[0]["type"]) == "threshold" and str(tr[0]["cond"]) == "chaptertime>=60"
			and str(tr[0]["script"]) == "toast(到位)",
		"FR9 旧格式两段式解析不变（迁移输入）")
	## =============================================================
	## FR10 【流程 F3】代码块运行时接口（script_runner／文本回退）+ 关卡状态 LevelState
	##     + 条件求值 / 循环变量代入 + 探针脚本沙箱
	## =============================================================
	_chk(FlowGraph.eval_cond("", {}) and FlowGraph.eval_cond("hp<50", {"hp": 30.0}) and not FlowGraph.eval_cond("hp<50", {"hp": 80.0})
			and FlowGraph.eval_cond("i>=2", {"i": 2.0}) and not FlowGraph.eval_cond("i>=2", {"i": 1.0})
			and FlowGraph.eval_cond("chaptertime>=60", {"chaptertime": 60.0}) and not FlowGraph.eval_cond("hp<<", {"hp": 1.0})
			and FlowGraph.eval_cond("hp>=50&&hp<100", {"hp": 75.0}) and not FlowGraph.eval_cond("life>=1", {}),
		"FR10 条件求值：留空=真／比较／循环变量 i／组合／编译失败=假／缺变量=假")
	_chk(FlowGraph.subst_loop_var(["i*10", "i", "hi", "3", " i "], 2) == ["i*10", "2", "hi", "3", "2"]
			and FlowGraph.subst_loop_var(["i"], -1) == ["i"],
		"FR10a 循环变量代入：形参整格写 i 才代入（i*10/hi 原样不半替换；非计次循环=原样）")
	BehaviorScore.clear()
	BehaviorScore._scores.clear()
	BehaviorScore._display.clear()
	LevelState.start_lives = 2
	LevelState.reset()
	var ls_ok := LevelState.lives == 2 and LevelState.score == 0
	LevelState.extend(1)
	ls_ok = ls_ok and LevelState.lives == 3 and BehaviorScore.read("extend") == 1
	LevelState.extend(-5)
	ls_ok = ls_ok and LevelState.lives == 3 ## 负数不减
	LevelState.miss()
	LevelState.miss()
	LevelState.miss()
	LevelState.miss()
	ls_ok = ls_ok and LevelState.lives == 0 and BehaviorScore.read("miss") == 4 ## 残机钳到 0
	LevelState.add_bonus(50)
	LevelState.apply("bonus", ["7"])
	LevelState.apply("graze", [])
	_chk(ls_ok and LevelState.score == 57 and BehaviorScore.read("bonus") == 2 and BehaviorScore.read("graze") == 1
			and not LevelState.apply("nope", []) and LevelState.arg_int(["x"], 0, 3) == 3 and LevelState.arg_int(["2.9"], 0, 3) == 2,
		"FR10b 关卡状态 LevelState：extend +1／负数无效／miss −1 且钳到 0／bonus 累分／行为检测同步（lives=%d score=%d）" % [LevelState.lives, LevelState.score])
	_chk(FlowScriptStore.path_of("__probe_x").begins_with(SANDBOX + "/"),
		"FR10c 探针脚本落在 Tests/_tmp 沙箱（实测 %s）" % FlowScriptStore.path_of("__probe_x"))
	BehaviorScore.clear()
	BehaviorScore._scores.clear()
	BehaviorScore._display.clear()
	LevelState.reset()
	_write_script("__probe_blk", "l_starter", {}, [
		FlowScript.make_block("if", ["extend>=1"], [{"op": "toast", "args": ["块内"]}]),
		{"op": "toast", "args": ["块外"]}])
	_write_script("__probe_ext", "l_threshold", {"条件": "extend>=1"}, [{"op": "toast", "args": ["加了残机"]}])
	var fl5 := _mkflow()
	_log.clear()
	fl5.start_rows([_row("q", 1, {"scripts": "__probe_blk;__probe_ext"})])
	fl5.tick()
	fl5.tick()
	_chk(_ops("script:__probe_blk:starter") == PackedStringArray(["toast(块外)"]) and _count("script:__probe_ext:") == 0
			and float(fl5._cond_vals({})["life"]) == 2.0 and float(fl5._cond_vals({})["extend"]) == 0.0,
		"FR10d 无 script_runner=文本回退：块外操作照发、块内操作不发；条件语境含 life/extend（实测 %s）" % str(_ops("script:__probe_blk:")))
	LevelState.extend(1)
	fl5.tick()
	_chk(_count("script:__probe_ext:threshold") == 1, "FR10e 阈值条件可读关卡状态（extend>=1 到达一次；实测 %d）" % _count("script:__probe_ext:threshold"))
	fl5.queue_free()
	var runs: Array = []
	var fl6 := _mkflow()
	fl6.script_runner = func(sc: FlowScript, fire: String, where: String, _mem: Dictionary): runs.append([sc.script_name, fire, where, sc.op_count()])
	fl6.start_rows([_row("q", 1, {"scripts": "__probe_blk"})])
	_log.clear()
	fl6.tick()
	fl6.tick()
	fl6.queue_free()
	_chk(runs.size() == 1 and str(runs[0][0]) == "__probe_blk" and str(runs[0][1]) == "starter"
			and str(runs[0][2]) == "script:__probe_blk:starter" and int(runs[0][3]) == 3 and _log.is_empty(),
		"FR10f script_runner 接口：宿主拿到结构化脚本（含代码块·操作节点计 3）、不再发文本 op_requested（实测 %s）" % str(runs))
	LevelState.start_lives = 0
	LevelState.reset()
	_cleanup()
	FlowScriptStore.dir_override = ""
	DirAccess.remove_absolute(ProjectSettings.globalize_path("res://" + SANDBOX))
	var leaked := PackedStringArray()
	for lf in ContentFS.list_dir(FlowScriptStore.DIR):
		if str(lf).begins_with("__probe_") or str(lf).begins_with("fm_"):
			leaked.append(str(lf))
	_chk(leaked.is_empty(), "FR10g 作者真实脚本目录无探针残留（实测 %s）" % ("/".join(leaked) if not leaked.is_empty() else "无"))
	print("FLOWRUNTIME_DONE fails=%d" % _fails.size())
	get_tree().quit(1 if _fails.size() > 0 else 0)
