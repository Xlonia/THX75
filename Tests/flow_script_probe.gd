extends Node
## =============================================================
## flow_script_probe —— 流程系统 F0→F1（作者批复 20261214）断言探针（无头）
## 覆盖：预设触发器表 PresetTriggers（32 个·g_/l_ 分级）／操作等级表 OpLevels／
## 脚本数据形态与等级规则 FlowScript（留空=false·章节例外）／节点图存读对称。
## 跑法：Godot_console.exe --headless --path . res://Tests/flow_script_probe.tscn
## =============================================================
var _fails: PackedStringArray = []

func _chk(cond: bool, msg: String) -> void:
	print("FSP %s %s" % ["OK  " if cond else "FAIL", msg])
	if not cond:
		_fails.append(msg)

func _pnames(preset: String, expected: Array) -> void:
	var got: Array = []
	for spec in PresetTriggers.params_of(preset):
		got.append(str((spec as Dictionary)["name"]))
	_chk(got == expected, "FS2 预设 %s 的形参=%s（实测 %s）" % [preset, str(expected), str(got)])

func _all_level(names: Array, lv: int, tag: String) -> void:
	var bad := PackedStringArray()
	for nm in names:
		if PresetTriggers.level_of(str(nm)) != lv:
			bad.append("%s=%d" % [str(nm), PresetTriggers.level_of(str(nm))])
	_chk(bad.is_empty(), "FS3 %s 全部=%d 级（异常：%s）" % [tag, lv, "/".join(bad) if not bad.is_empty() else "无"])

func _ready() -> void:
	## 看门狗：探针中途因脚本错误中止时 _ready 不会再走到 quit——到点强制退出并报出来（m206）
	get_tree().create_timer(600.0).timeout.connect(func() -> void:
		print("FSP FAIL 看门狗：探针 600 秒未结束（中途脚本错误？）")
		print("FLOWSCRIPT_DONE fails=%d" % (_fails.size() + 1))
		get_tree().quit(2))
	## —— FS1 预设表完整性（策划案里的触发器=系统提供的预设；批复 5：g_/l_ 分级）——
	var names: Array = PresetTriggers.names()
	_chk(names.size() == 32, "FS1 预设触发器共 32 个（角色 13+符卡 6+独有章节 5+全局关卡 8；实测 %d）" % names.size())
	var bad := PackedStringArray()
	for nm in names:
		var p: Dictionary = PresetTriggers.get_preset(str(nm))
		for key in ["level", "zh", "params", "src", "fire", "host"]:
			if not p.has(key):
				bad.append("%s.%s" % [str(nm), key])
		for spec in PresetTriggers.params_of(str(nm)):
			for key in ["name", "type", "hint", "dflt"]:
				if not (spec as Dictionary).has(key):
					bad.append("%s.形参.%s" % [str(nm), key])
	_chk(bad.is_empty(), "FS1 每个预设有 level/zh/params/src/fire/host，形参四字段齐全（异常：%s）" % ("/".join(bad) if not bad.is_empty() else "无"))
	## —— FS2 预设形参（触发器节点的参数决定检测什么）——
	_pnames("l_threshold", ["条件"])
	_pnames("g_threshold", ["条件"])
	_pnames("l_feedback", ["事件"])
	_pnames("g_feedback", ["事件"])
	_pnames("dmapproach", ["距离数字", "弹幕选择器"])
	_pnames("dmif", ["条件", "弹幕选择器"])
	_pnames("smif", ["条件", "弹幕选择器"])
	_pnames("deathrattle", ["弹幕事件选择器"])
	_pnames("spellstartc", ["序号"])
	_pnames("spelltickc", ["序号"])
	_pnames("spellfinc", ["序号"])
	_pnames("movetick", [])
	_pnames("danmaku", [])
	_pnames("l_starter", [])
	_pnames("g_starter", [])
	_chk(PresetTriggers.norm("globe_starter") == "g_starter" and PresetTriggers.norm("local_threshold") == "l_threshold",
		"FS2b 策划案别名 globe_→g_ / local_→l_ 归一")
	_chk(PresetTriggers.params_of("no_such") == [] and not PresetTriggers.has("no_such")
			and not PresetTriggers.has("starter") and not PresetTriggers.has("threshold"),
		"FS2c 未登记预设与裸名 starter/threshold：has=false")
	## —— FS3 预设等级（作者口径：角色(符卡)<章节<场地<关卡；批复 5：g_*=关卡级，l_*=章节级）——
	_all_level(["movetick", "statictick", "slowtick", "fasttick", "movestart", "staticstart", "slowstart",
		"faststart", "danmaku", "deathrattle", "dmapproach", "dmif", "smif"], PresetTriggers.LV_CHARA, "角色触发器 13 个")
	_all_level(["spelltick", "spellstart", "spellfin", "spelltickc", "spellstartc", "spellfinc"], PresetTriggers.LV_CHARA, "符卡触发器 6 个")
	_all_level(["l_starter", "l_finner", "l_ticker", "l_threshold", "l_feedback"], PresetTriggers.LV_CHAPTER, "独有章节触发器 5 个")
	_all_level(["stage", "settle", "g_starter", "g_finner", "g_ticker", "g_next", "g_threshold", "g_feedback"], PresetTriggers.LV_LEVEL, "全局关卡触发器 8 个")
	_chk(PresetTriggers.names_of_level(PresetTriggers.LV_FIELD).is_empty(), "FS3 场地级预设暂无（策划案没有场地触发器）")
	_chk(PresetTriggers.level_of("no_such") == -1, "FS3 未登记预设 level_of=-1（实测 %d）" % PresetTriggers.level_of("no_such"))
	## —— FS4 旧格式类型经 legacy_preset 映射到预设表 + CharFlow 同名 ——
	var parsed: Array = ChapterData.parse_triggers("starter:toast(开场);threshold:chaptertime>=60=toast(到位);feedback:hit=toast(x);ticker:toast(y)")
	var pmiss := PackedStringArray()
	for tr in parsed:
		var lp := FlowScriptStore.legacy_preset(str(tr["type"]), "local")
		var gp := FlowScriptStore.legacy_preset(str(tr["type"]), "globe")
		if not PresetTriggers.has(lp) or not PresetTriggers.has(gp):
			pmiss.append("%s→%s/%s" % [str(tr["type"]), lp, gp])
	_chk(parsed.size() == 4 and pmiss.is_empty(), "FS4a 章节旧格式类型经 legacy_preset(local/globe) 均落入预设表（缺：%s）" % ("/".join(pmiss) if not pmiss.is_empty() else "无"))
	var missing := PackedStringArray()
	for t in ["starter", "finner", "stage", "settle", "next", "ticker", "threshold", "feedback"]:
		var gp2 := FlowScriptStore.legacy_preset(t, "globe")
		if not PresetTriggers.has(gp2):
			missing.append(t)
	_chk(missing.is_empty(), "FS4b ChapterFlow 现用八个类型名经 legacy_preset 全部在预设表（缺：%s）" % ("/".join(missing) if not missing.is_empty() else "无"))
	var cfs: Array = CharFlowData.parse_gd("## THX CHARFLOW v1\n## @name: t1\n## @owner: *\n## @trigger: smif | cond:hp>>0.5\n## F danmaku | ev:demo_aimed\n")
	_chk(cfs.size() == 1 and PresetTriggers.has(str((cfs[0] as CharFlowData).trigger)), "FS4c CharFlow 的 @trigger 名（smif）在预设表")
	## —— FS5 操作等级表 ——
	var sig_miss := PackedStringArray()
	for op in FlowSignature.SIGNATURES:
		if not OpLevels.is_registered(str(op)):
			sig_miss.append(str(op))
	_chk(sig_miss.is_empty(), "FS5a FlowSignature 已声明的 %d 个操作全部登记等级（缺：%s）" % [
		FlowSignature.SIGNATURES.size(), "/".join(sig_miss) if not sig_miss.is_empty() else "无"])
	var host_ops := PackedStringArray()
	for op in ["toast", "print", "playclips", "cancel", "letenemy", "letchara"]:
		if not OpLevels.is_registered(op):
			host_ops.append(op)
	_chk(host_ops.is_empty(), "FS5b 现有脚本操作集（toast/print/playclips/cancel/letenemy/letchara）全部登记（缺：%s）" % ("/".join(host_ops) if not host_ops.is_empty() else "无"))
	var lv_ops := ["graze", "miss", "extend", "bomb", "spell", "bonus", "ruleget", "ruleset", "rulereset",
		"display", "effect", "image", "dialog", "setpause", "settempo"]
	var lv_bad := PackedStringArray()
	for op in lv_ops:
		if OpLevels.level_of(op) != PresetTriggers.LV_LEVEL:
			lv_bad.append(op)
	_chk(lv_ops.size() == 15 and lv_bad.is_empty(), "FS5c 策划案关卡操作 15 个全部=关卡级（异常：%s）" % ("/".join(lv_bad) if not lv_bad.is_empty() else "无"))
	var ch_bad := PackedStringArray()
	for op in ["letenemy", "letchara", "setdanmakurate", "cancel", "behaviorreset"]:
		if OpLevels.level_of(op) != PresetTriggers.LV_CHAPTER:
			ch_bad.append(op)
	_chk(ch_bad.is_empty(), "FS5d 策划案章节操作 5 个全部=章节级（异常：%s）" % ("/".join(ch_bad) if not ch_bad.is_empty() else "无"))
	var cr_bad := PackedStringArray()
	for op in ["damage", "setresource", "setclip", "removeclip", "setdamage", "setspell", "stop", "itemget",
		"setspeed", "banshoot", "danmaku", "clean", "reflex", "inverse", "inversep", "totarget",
		"inheritdamage", "setdanmaku", "revolt", "svgresign", "playclips", "loopclips"]:
		if OpLevels.level_of(op) != PresetTriggers.LV_CHARA:
			cr_bad.append(op)
	_chk(cr_bad.is_empty(), "FS5e 策划案角色操作 22 个全部=角色级（异常：%s）" % ("/".join(cr_bad) if not cr_bad.is_empty() else "无"))
	_chk(OpLevels.level_of(" DANMAKU ") == PresetTriggers.LV_CHARA and OpLevels.level_of("no_such") == -1
			and not OpLevels.is_registered("no_such"), "FS5f 操作名大小写/空白不敏感·未登记=-1")
	## —— FS6 等级规则真值表（触发者不能僭越实体+章节例外）——
	var mism := 0
	for t in 4:
		for o in 4:
			for m in 4:
				var expect: bool = (t <= m) and (o <= m or (m == PresetTriggers.LV_CHAPTER and o == PresetTriggers.LV_LEVEL))
				if FlowScript.rule_allows(t, o, m) != expect:
					mism += 1
	_chk(mism == 0, "FS6 等级规则 4×4×4=64 组合与手写真值表一致（不符 %d）" % mism)
	_chk(not FlowScript.rule_allows(0, 3, 0), "FS6a 角色上：流程不能执行关卡操作")
	_chk(FlowScript.rule_allows(0, 3, 1), "FS6b 章节上：可以执行关卡操作（例外·策划案原文）")
	_chk(not FlowScript.rule_allows(3, 0, 1), "FS6c 章节上：关卡级触发器节点不放行（批复 3：只放行关卡操作）")
	_chk(not FlowScript.rule_allows(0, 3, 2), "FS6d 场地上：关卡操作不放行（批复 4：暂时不放行）")
	_chk(not FlowScript.rule_allows(1, 0, 0), "FS6e 角色上：章节级触发器节点不放行（触发者不能僭越实体）")
	_chk(FlowScript.rule_allows(3, 3, 3), "FS6f 关卡上：全部放行")
	## —— FS7 脚本数据形态（触发器节点→操作节点；批复 1：留空=false）——
	var blank := FlowScript.make("never_run", "", {}, [{"op": "toast", "args": ["不会触发"]}])
	_chk(blank.is_blank() and blank.trigger_level() == PresetTriggers.LV_CHARA,
		"FS7a 触发器节点留空=false（不触发）·等级=角色级")
	_chk(blank.allowed_mounts() == ["chara", "spell", "chapter", "field", "level"],
		"FS7b 留空触发器的脚本等级检查可挂全部五类实体（实测 %s）" % str(blank.allowed_mounts()))
	var generic := FlowScript.make("reflect_near", "dmapproach", {"距离数字": "60"}, [{"op": "reflex", "args": [""]}])
	_chk(generic.level() == PresetTriggers.LV_CHARA and generic.allowed_mounts().size() == 5,
		"FS7c 角色级脚本（dmapproach→reflex）可挂全部五类实体——一个触发器节点为不同种类实体共用")
	var chap := FlowScript.make("ch_greet", "l_starter", {}, [{"op": "toast", "args": ["道中"]}])
	_chk(not chap.mount_allowed("chara") and not chap.mount_allowed("spell") and chap.mount_allowed("chapter")
			and chap.mount_allowed("field") and chap.mount_allowed("level"),
		"FS7d 章节级脚本（l_starter→toast）不可挂角色/符卡·可挂章节/场地/关卡")
	var exc := FlowScript.make("ch_dialog", "l_starter", {}, [{"op": "dialog", "args": ["", ""]}])
	_chk(exc.mount_allowed("chapter") and not exc.mount_allowed("chara") and not exc.mount_allowed("field")
			and exc.mount_allowed("level"), "FS7e 章节+关卡操作 dialog：章节可挂（例外）·角色/场地不可·关卡可挂")
	var vc: PackedStringArray = exc.level_violations("chara")
	_chk(vc.size() == 2 and str(vc[0]).contains("l_starter") and str(vc[1]).contains("dialog")
			and exc.level_violations("chapter").is_empty() and exc.level_violations("field").size() == 1
			and exc.level_violations("nope").size() == 1,
		"FS7f 越界明细按节点点名（角色 2 条=触发器节点+操作节点/章节 0 条/场地 1 条/未知实体 1 条；实测角色 %d 条）" % vc.size())
	_chk(str(exc.level_violations("field")[0]).contains("dialog") and str(exc.level_violations("field")[0]).contains("场地"),
		"FS7f2 明细文案含操作名与挂载实体名（%s）" % str(exc.level_violations("field")[0]))
	var bad_trig := FlowScript.make("x", "g_starter", {}, [])
	_chk(not bad_trig.mount_allowed("chapter") and bad_trig.mount_allowed("level")
			and str(bad_trig.level_violations("chapter")[0]).contains("g_starter"),
		"FS7g 关卡级触发器节点 g_starter：章节不可挂·关卡可挂·明细点名 g_starter")
	## —— FS8 字典往返 + 步骤/文本形态 ——
	var src := FlowScript.make("round", "l_threshold", {"条件": "chaptertime>=60"},
		[{"op": "danmaku", "args": ["demo_aimed", "closest()"]}, {"op": "toast", "args": ["到位"]}])
	var back := FlowScript.from_dict(JSON.parse_string(JSON.stringify(src.to_dict())))
	_chk(back.to_dict() == src.to_dict(), "FS8 to_dict→JSON→from_dict 往返相等")
	_chk(back.op_step(0) == {"op": "danmaku", "arg": "demo_aimed", "params": "closest()"},
		"FS8b 操作节点→既有步骤形态 {op,arg,params}（FlowSignature 形参序；实测 %s）" % str(back.op_step(0)))
	_chk(back.op_text(0) == "danmaku(demo_aimed,closest())" and back.op_text(1) == "toast(到位)",
		"FS8c 操作节点→执行文本（实测 %s / %s）" % [back.op_text(0), back.op_text(1)])
	## —— FS9 静态检查（errors 红 + warnings 琥珀）——
	var v1 := FlowScript.make("v", "no_such_preset", {}, [{"op": "no_such_op", "args": []}, {"op": "", "args": []}])
	var e1 := v1.errors()
	var w1 := v1.warnings()
	_chk(e1.size() == 2 and w1.size() == 1 and v1.validate().size() == 3,
		"FS9 errors=2(未登记预设+空操作名) / warnings=1(未登记操作)（实测 e=%d w=%d）" % [e1.size(), w1.size()])
	var v2 := FlowScript.make("v2", "l_threshold", {}, [])
	_chk(v2.errors().size() == 1 and str(v2.errors()[0]).contains("条件") and v2.warnings().size() == 1,
		"FS9b l_threshold 未填「条件」=error，无操作=warning（e=%s / w=%s）" % ["｜".join(v2.errors()), "｜".join(v2.warnings())])
	_chk(blank.errors().is_empty() and blank.warnings().size() == 1 and str(blank.warnings()[0]).contains("留空"),
		"FS9c 留空触发器：无 error，warning 提醒不会触发")
	_chk(src.validate().is_empty(), "FS9d 合规脚本 validate 无提示")
	## —— NG1 节点图存读对称（F1 原地改造：trig 预设槽 / func 接续+形参 / 数据线）——
	var NG: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/node_graph.gd")
	var g: Control = NG.new()
	add_child(g)
	g.size = Vector2(1200, 600)
	var t0: String = g.add_node("trig", Vector2(40, 80))
	g.set_node_preset(t0, "l_threshold")
	var p1: String = g.add_node("prop", Vector2(40, 220))
	var s1: String = g.add_node("tsel", Vector2(360, 220))
	var f1: String = g.add_node("func", Vector2(360, 80))
	g.set_node_op(f1, "danmaku")
	var fn: Dictionary = g.get_node_by_id(f1)
	(fn["params"][1] as Dictionary)["value"] = "demo_aimed"
	var ok_exec: bool = g.try_connect(t0, f1, 0) ## 接续（flow→flow）
	var ok_prop: bool = g.try_connect(p1, t0, 1) ## 命题三角→l_threshold 条件槽（prop→prop）
	var ok_tsel: bool = g.try_connect(s1, f1, 2) ## 目标选择器（list）→danmaku 目标槽（list）
	_chk(ok_exec and ok_prop and ok_tsel, "NG1_pre 接续线+命题数据线+选择器数据线均连通（%s/%s/%s）" % [str(ok_exec), str(ok_prop), str(ok_tsel)])
	var txt: String = g.serialize()
	var g2: Control = NG.new()
	add_child(g2)
	var ok_load: bool = g2.deserialize(txt)
	var t2: Dictionary = g2.get_node_by_id(t0)
	var f2: Dictionary = g2.get_node_by_id(f1)
	var pr2: Dictionary = g2.get_node_by_id(p1)
	_chk(ok_load and g2.nodes.size() == 4, "NG1 节点图存→读：4 个节点全部读回")
	_chk(str(f2.get("func_op", "")) == "danmaku" and str(f2.get("title", "")) == "操作：danmaku",
		"NG1a 操作节点读回保留 func_op=danmaku 与标题（实测 func_op=%s title=%s）" % [str(f2.get("func_op", "")), str(f2.get("title", ""))])
	var fp: Array = f2.get("params", [])
	_chk(fp.size() == 3 and str(fp[0].get("from", "")) == t0 and str(fp[1].get("value", "")) == "demo_aimed"
			and str(fp[2].get("from", "")) == s1 and str(fp[2].get("dtype", "")) == "list",
		"NG1b 操作节点读回保留接续线/形参值/外供选择器线与端口形状")
	_chk(str(pr2.get("out_dtype", "")) == "prop" and FlowGraph.preset_of(t2) == "l_threshold"
			and str((t2.get("params", []) as Array)[1].get("from", "")) == p1,
		"NG1c 触发器节点预设与条件外供线读回保留")
	var g3: Control = NG.new()
	add_child(g3)
	var old_ok: bool = g3.deserialize("{\"format\":\"thx_flow_v1\",\"nodes\":[{\"id\":\"a\",\"type\":\"trig\",\"title\":\"触发器的信号\",\"top_open\":false,\"pos\":[1,2],\"params\":[{\"name\":\"信号\",\"kind\":\"value\",\"value\":\"starter\",\"from\":\"\"}]}]}")
	var on: Dictionary = g3.get_node_by_id("a")
	_chk(old_ok and str(on.get("out_dtype", "")) == "flow" and str((on.get("params", []) as Array)[0].get("dtype", "")) == "flow",
		"NG1d 旧格式文件（thx_flow_v1 无新字段）仍可读，缺省回落流程形")
	for gg in [g, g2, g3]:
		gg.queue_free()
	## ========== FS10【流程 F2】作用范围分组／操作说明表／三处 scripts 列／旧格式转换 ==========
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://Tests/_tmp"))
	var t10_p_seen := {}
	var t10_p_total := 0
	for t10_s0 in ["chara", "spell", "chapter", "level"]:
		for t10_pg0 in PresetTriggers.groups(str(t10_s0)):
			for t10_pn0 in (t10_pg0 as Array)[1]:
				t10_p_total += 1
				t10_p_seen[str(t10_pn0)] = PresetTriggers.has(str(t10_pn0))
	_chk(t10_p_total == 32 and t10_p_seen.size() == 32 and not t10_p_seen.values().has(false),
		"FS10a 角色/符卡/章节/关卡四范围的预设分组=32 个且不重复且全登记（实测 %d/%d）" % [t10_p_total, t10_p_seen.size()])
	_chk(PresetTriggers.scope_of("spelltick") == "spell" and PresetTriggers.scope_of("spelltickc") == "chara"
		and PresetTriggers.scope_of("l_ticker") == "chapter" and PresetTriggers.scope_of("g_next") == "level",
		"FS10b 预设所属作用范围（符卡触发器/角色符卡触发器/独有/全局）")
	var t10_fgp: Array = PresetTriggers.groups("field")
	_chk(t10_fgp.size() == 2 and (t10_fgp[0] as Array)[1].size() == 3 and (t10_fgp[1] as Array)[1].size() == 13,
		"FS10c 场地范围=进入/离开/在范围内 3 个+角色触发器 13 个")
	var t10_o_seen := {}
	var t10_o_total := 0
	var t10_blk_scopes: Array = [] ## 【流程 F3】代码块分组出现在哪些范围
	for t10_s1 in ["chara", "chapter", "level"]:
		for t10_og0 in FlowSignature.groups(str(t10_s1)):
			for t10_on0 in (t10_og0 as Array)[1]:
				if str(t10_on0) in FlowSignature.BLOCK_OPS:
					if not t10_blk_scopes.has(str(t10_s1)):
						t10_blk_scopes.append(str(t10_s1))
					continue
				t10_o_total += 1
				t10_o_seen[str(t10_on0)] = true
	var t10_lv_non_blk: Array = OpLevels.names().filter(func(x): return not FlowSignature.BLOCK_OPS.has(str(x)))
	_chk(t10_o_total == 49 and t10_o_seen.size() == 47 and t10_lv_non_blk.size() == 47,
		"FS10d 角色/章节/关卡三范围的操作分组（不含语句节点）=47 个且不重复（46+通用流程 warning·m207+setloot/droploot·三范围共 49 次；实测 %d/%d/%d）" % [t10_lv_non_blk.size(), t10_o_total, t10_o_seen.size()])
	_chk(t10_blk_scopes.size() == 3 and t10_blk_scopes == (["chara", "chapter", "level"] as Array),
		"FS10d2 语句节点分组（if/for/while）出现在全部三个范围的操作菜单里（实测 %s）" % str(t10_blk_scopes))
	var t10_sp_ops: Array = FlowSignature.op_names("spell")
	_chk(t10_sp_ops.size() == 26 and str(t10_sp_ops[0]) == "svgresign" and t10_sp_ops.has("clean") and t10_sp_ops.has("toast"),
		"FS10e 符卡范围=角色级 26 个（符卡的操作排前·m207+setloot/droploot）")
	var t10_f_has_lv := false
	var t10_f_cnt := 0
	for t10_fo0 in FlowSignature.op_names("field"):
		t10_f_cnt += 1
		if OpLevels.level_of(str(t10_fo0)) == PresetTriggers.LV_LEVEL:
			t10_f_has_lv = true
	_chk(not t10_f_has_lv and t10_f_cnt == 31, "FS10f 场地范围=章节 5+角色 26（m207），不含关卡操作（批复 4）")
	var t10_doc_missing: Array = []
	for t10_dn0 in OpLevels.names():
		var t10_ddoc := FlowSignature.doc_of(str(t10_dn0))
		if t10_ddoc.is_empty() or str(t10_ddoc.get("zh", "")).strip_edges() == "":
			t10_doc_missing.append(str(t10_dn0))
	_chk(t10_doc_missing.is_empty() and FlowSignature.OP_DOC.size() == OpLevels.LEVELS.size(),
		"FS10g 每个操作都有说明（缺：%s；表 %d/%d）" % [str(t10_doc_missing), FlowSignature.OP_DOC.size(), OpLevels.LEVELS.size()])
	_chk(FlowSignature.scope_of_op("svgresign") == "spell" and FlowSignature.scope_of_op("damage") == "chara"
		and FlowSignature.scope_of_op("letenemy") == "chapter" and FlowSignature.scope_of_op("dialog") == "level",
		"FS10h 操作所属作用范围")
	var t10_legacy_txt := "spell_name,spellstart,spellfin,spelltick\nsp_a,\"[]\",,\"[]\"\n"
	var t10_la: Array = SpellData.parse_csv(t10_legacy_txt)
	_chk(t10_la.size() == 1 and str((t10_la[0] as SpellData).scripts) == "", "FS10i 旧四列 spell.csv 仍可读（scripts=空）")
	var t10_spx := SpellData.new()
	t10_spx.spell_name = "sp_x"
	t10_spx.scripts = "a;b"
	var t10_round_txt := SpellData.save_csv([t10_spx])
	var t10_lb: Array = SpellData.parse_csv(t10_round_txt)
	_chk(t10_round_txt.begins_with(SpellData.CSV_HEADER) and t10_lb.size() == 1 and (t10_lb[0] as SpellData).scripts_list() == PackedStringArray(["a", "b"]),
		"FS10j spell.csv 五列往返保 scripts（头=%s）" % t10_round_txt.get_slice("\n", 0))
	FieldRules.clear()
	FieldRules.register({"id": "fsp_r", "tag": "t", "chara": true, "box": [0.0, 0.0, 10.0, 10.0], "scripts": "x;y"})
	var t10_fr_path := "res://Tests/_tmp/fsp_field.csv"
	var t10_fs_err := FieldRules.save_csv(t10_fr_path)
	FieldRules.clear()
	var t10_n_fr := FieldRules.load_csv(t10_fr_path)
	var t10_got_rule := FieldRules.get_rule("fsp_r")
	_chk(t10_fs_err == "" and t10_n_fr == 1 and str(t10_got_rule.get("scripts", "")) == "x;y" and FieldRules.rules_with_scripts().size() == 1,
		"FS10k field_rules.csv 往返保 scripts（err=%s n=%d scripts=%s）" % [t10_fs_err, t10_n_fr, str(t10_got_rule.get("scripts", ""))])
	FieldRules.clear()
	FieldRules.load_csv(THXKit.kpath("res://addons/thx_gamekit/data/field_rules.csv"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(t10_fr_path))
	var t10_ns: Dictionary = FlowScriptStore.nodes_from_steps([
		{"op": "svgresign", "arg": "", "params": "序号=0"},
		{"op": "clean", "arg": "", "params": "inspellrange"},
		{"op": "inverse", "arg": "onami", "params": "radius(120)"}], "spellstart")
	var t10_sc_ns: FlowScript = (FlowGraph.compile(t10_ns.get("nodes", []), "mig") as Dictionary).get("script")
	_chk(t10_sc_ns != null and t10_sc_ns.trigger_preset == "spellstart" and t10_sc_ns.ops.size() == 3
		and str(t10_sc_ns.ops[0]["args"][0]) == "0" and str(t10_sc_ns.ops[1]["args"][0]) == "inspellrange"
		and str(t10_sc_ns.ops[2]["args"][0]) == "onami" and str(t10_sc_ns.ops[2]["args"][1]) == "radius(120)",
		"FS10l 旧符卡三列步骤→脚本节点（kv 形参取右值·arg 空取 params）")
	var t10_cfs: Array = CharFlowData.parse_gd("## THX CHARFLOW v1\n## @name: cf_a\n## @owner: Youshio\n## @trigger: dmapproach | dist:100 | sel:radius(60)\n## F inverse | sel:shape=circle,r=60 | ev:onami | every:30\n## F toast\n")
	var t10_cfr: Dictionary = FlowScriptStore.from_char_flow(t10_cfs[0]) if t10_cfs.size() == 1 else {}
	var t10_cfs2: FlowScript = t10_cfr.get("script")
	_chk(t10_cfs2 != null and t10_cfs2.trigger_preset == "dmapproach" and str(t10_cfs2.trigger_params.get("距离数字", "")) == "100"
		and t10_cfs2.ops.size() == 2 and str(t10_cfs2.ops[0]["op"]) == "inverse" and str(t10_cfs2.ops[0]["args"][0]) == "onami"
		and str(t10_cfs2.ops[0]["args"][1]) == "radius(60)" and (t10_cfr.get("notes", PackedStringArray()) as PackedStringArray).size() == 1,
		"FS10m CHARFLOW→脚本（dist/sel/ev 映射·every 记提示；实测 %s）" % str(t10_cfr))
	var t10_cf_path := "res://Tests/_tmp/fsp_charflow.gd"
	var t10_fl_b := CharFlowData.new()
	t10_fl_b.flow_name = "cf_keep"
	t10_fl_b.owner = "*"
	t10_fl_b.trigger = "movetick"
	var t10_rw_err := FlowScriptStore.rewrite_char_flow_file(t10_cf_path, {"cf_keep": t10_fl_b, "cf_a": t10_cfs[0]},
		{"cf_keep": t10_cf_path, "cf_a": "gameAssetBase/progess.gd"})
	var t10_cf_txt := FileAccess.get_file_as_string(t10_cf_path)
	_chk(t10_rw_err == "" and t10_cf_txt.contains("cf_keep") and not t10_cf_txt.contains("cf_a"), "FS10n CHARFLOW 来源文件重写只留本文件的流程")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(t10_cf_path))
	## ========== FS11【流程 F3/m206】语句节点（括号＋语块 if/for/while）+ 关卡操作形参登记 ==========
	_chk(FlowSignature.has_signature("graze") and FlowSignature.params_of("graze").size() == 1
		and FlowSignature.params_of("miss").is_empty() and FlowSignature.params_of("dialog").size() == 2
		and FlowSignature.params_of("settempo").size() == 4 and FlowSignature.params_of("display").size() == 4,
		"FS11a 关卡操作按策划案形参登记（graze 1／miss 0／dialog 2／settempo 4／display 4＝位置,字符串,字体,解除条件·m207）")
	var t11_nosig: Array = []
	for t11_op0 in FlowSignature.op_names("level"):
		if not FlowSignature.has_signature(str(t11_op0)):
			t11_nosig.append(str(t11_op0))
	_chk(t11_nosig.is_empty() and FlowSignature.op_names("level").size() == 15, "FS11b 关卡操作 15 个全部有形参表（缺：%s）" % str(t11_nosig))
	_chk(FlowSignature.dtype_of(FlowSignature.params_of("if")[0]) == "prop" and str(FlowSignature.params_of("if")[0].get("name", "")) == "条件"
		and str(FlowSignature.params_of("for")[0].get("name", "")) == "遍历"
		and FlowSignature.dtype_of(FlowSignature.params_of("while")[0]) == "prop" and str(FlowSignature.params_of("while")[0].get("name", "")) == "条件"
		and str(FlowSignature.params_of("warning")[0].get("name", "")) == "字符串",
		"FS11c 语句节点的括号：if=条件（命题·三角）／for=遍历／while=条件；通用流程 warning=字符串")
	_chk(OpLevels.is_registered("if") and OpLevels.is_registered("for") and OpLevels.is_registered("while") and OpLevels.is_registered("warning")
		and OpLevels.level_of("while") == PresetTriggers.LV_CHARA and OpLevels.level_of("warning") == PresetTriggers.LV_CHARA
		and not FlowSignature.doc_of("if").is_empty() and str(FlowSignature.doc_of("if").get("src", "")).contains("顶部开口")
		and str(FlowSignature.doc_of("while").get("zh", "")).contains("反复执行")
		and str(FlowSignature.doc_of("warning").get("zh", "")).contains("您在此处标注了一项值得注意的事情")
		and str(FlowSignature.doc_of("for").get("zh", "")).contains("使得每个"),
		"FS11d 语句节点/通用流程登记等级（角色级）与说明（出处=作者批复）")
	_chk(FlowSignature.BLOCK_OPS == ["if", "for", "while"] and str(FlowSignature.GENERIC_GROUP[1]) == str(["warning"])
		and str(FlowSignature.BLOCK_GROUP[1]) == str(["if", "for", "while"]),
		"FS11e 语句节点组=if/for/while；通用流程组=warning")
	var t11_gbad: Array = []
	for t11_sc0 in ["chara", "spell", "chapter", "field", "level"]:
		var t11_gs0: Array = FlowSignature.groups(str(t11_sc0))
		if t11_gs0.size() < 2 or str(t11_gs0[t11_gs0.size() - 2][1]) != str(["warning"]) or str(t11_gs0[t11_gs0.size() - 1][1]) != str(["if", "for", "while"]):
			t11_gbad.append(str(t11_sc0))
	_chk(t11_gbad.is_empty(), "FS11f 五个范围的菜单末尾都有通用流程组与语句节点组（缺：%s）" % str(t11_gbad))
	var t11_blk := FlowScript.make_block("if", ["hp<50"], [{"op": "toast", "args": ["低血量"]},
		FlowScript.make_block("for", ["enemies"], [{"op": "damage", "args": ["", "1"]}])],
		[{"op": "print", "args": ["满血"]}])
	var t11_sc := FlowScript.make("t11", "movetick", {}, [t11_blk, {"op": "bomb", "args": ["1"]}])
	var t11_back := FlowScript.from_dict(JSON.parse_string(JSON.stringify(t11_sc.to_dict())))
	_chk(t11_back.to_dict() == t11_sc.to_dict() and t11_sc.op_count() == 6 and t11_back.op_count() == 6,
		"FS11g 代码块 to_dict→JSON→from_dict 往返不变（节点数 6：if+toast+for+damage+print+bomb）")
	var t11_wt := FlowScript.make("t11w", "movetick", {}, [FlowScript.make_block("while", ["graze<3"], [{"op": "graze", "args": [""]}])])
	_chk(t11_sc.op_text(0) == "if(hp<50){toast(低血量);for(enemies){damage(,1)}}else{print(满血)}"
		and t11_sc.op_text(1) == "bomb(1)" and t11_sc.op_step(0).is_empty()
		and t11_wt.op_text(0) == "while(graze<3){graze()}"
		and t11_wt.from_dict(JSON.parse_string(JSON.stringify(t11_wt.to_dict()))).to_dict() == t11_wt.to_dict(),
		"FS11h 代码块伪文本（编译预览用）与步骤形态；while 同一套且存读往返不变——实测 %s" % t11_wt.op_text(0))
	var t11_lv := FlowScript.make("t11lv", "", {}, [FlowScript.make_block("for", ["3"], [
		{"op": "dialog", "args": ["d", "t"]}, FlowScript.make_block("if", ["1"], [], [{"op": "bonus", "args": ["100"]}])])])
	var t11_v := t11_lv.level_violations("field")
	_chk(t11_lv.op_level_max() == PresetTriggers.LV_LEVEL and t11_lv.allowed_mounts() == (["chapter", "level"] as Array)
		and t11_lv.level_violations("chara").size() == 2 and t11_v.size() == 2
		and str(t11_v[0]).contains("语句节点 1「循环」内 操作节点 1「dialog」（关卡级）")
		and str(t11_v[1]).contains("语句节点 1「循环」内 语句节点 2「如果」否则 操作节点 1「bonus」（关卡级）"),
		"FS11i 等级递归：语块内最高操作=语句等级；越界点名带路径（实测 %s）" % "｜".join(t11_v))
	var t11_bad := FlowScript.make("t11bad", "", {}, [FlowScript.make_block("if", [""], [], []),
		FlowScript.make_block("for", ["2"], [{"op": "toast", "args": [""]}])])
	var t11_be := t11_bad.errors()
	var t11_bw := t11_bad.warnings()
	_chk(t11_be.size() == 1 and str(t11_be[0]) == "语句节点 2「循环」内 操作节点 1「toast」的参数「文本」未填",
		"FS11j 检查（红）：语块内操作形参未填；括号留空不算错——实测 %s" % "｜".join(t11_be))
	_chk(t11_bw.size() == 3 and str(t11_bw[1]) == "语句节点 1「如果」的语块里没有操作节点——把节点接到它的「语块起点」圆环（或拖到顶部开口）"
		and str(t11_bw[2]) == "语句节点 1「如果」的括号「条件」留空=恒成立（「否则」语块里的操作节点不会执行）",
		"FS11k 检查（琥珀）：语块内为空／括号留空=恒成立——实测 %s" % "｜".join(t11_bw))
	var t11_bw2: PackedStringArray = FlowScript.make("t11w2", "", {}, [FlowScript.make_block("for", [""], [{"op": "print", "args": ["x"]}])]).warnings()
	_chk(t11_bw2.size() == 2 and str(t11_bw2[1]) == "语句节点 1「循环」的括号「遍历」留空=按 enemies() 对每个敌方角色执行一次",
		"FS11l 循环「遍历」留空=琥珀提醒（按 enemies()）——实测 %s" % "｜".join(t11_bw2))
	var t11_bw3: PackedStringArray = FlowScript.make("t11w3", "movetick", {}, [FlowScript.make_block("while", [""], [{"op": "print", "args": ["x"]}])]).warnings()
	_chk(t11_bw3.size() == 1 and str(t11_bw3[0]) == "语句节点 1「当…时」的括号「条件」留空=恒成立——每次触发都会执行满 256 次后强制停止",
		"FS11m while 括号留空=琥珀提醒（执行满上限后停止）——实测 %s" % "｜".join(t11_bw3))
	## ========== FS12【m206】通用流程 warning（#warning 式手动警告）+ display 位置/锚点/字体 ==========
	_chk(FlowScript.WARNING_TEXT == "您在此处标注了一项值得注意的事情：", "FS12a warning 文案常量=策划案原文（新二 L1455）")
	var t12_wn := FlowScript.make("t12w", "movetick", {}, [{"op": "warning", "args": ["这里以后要改成按残机数分支"]}, {"op": "toast", "args": ["x"]},
		FlowScript.make_block("if", ["1"], [{"op": "warning", "args": ["块内备忘"]}])])
	var t12_ww := t12_wn.warnings()
	_chk(t12_wn.errors().is_empty() and t12_ww.size() == 2
		and str(t12_ww[0]) == "操作节点 1「warning」：您在此处标注了一项值得注意的事情：这里以后要改成按残机数分支"
		and str(t12_ww[1]) == "语句节点 3「如果」内 操作节点 1「warning」：您在此处标注了一项值得注意的事情：块内备忘",
		"FS12b warning 节点存在=检查面板留一条黄色警告（带节点路径；不算错、不阻断存盘）——实测 %s" % "｜".join(t12_ww))
	var t12_we := FlowScript.make("t12e", "movetick", {}, [{"op": "warning", "args": [""]}])
	var t12_wew := t12_we.warnings()
	_chk(t12_we.errors().size() == 1 and str(t12_we.errors()[0]).contains("操作节点 1「warning」的参数「字符串」未填")
		and t12_wew.size() == 1 and str(t12_wew[0]).ends_with("：（未填写内容）"),
		"FS12c warning 字符串未填=红字点名（与其它必填形参同一口径）；琥珀条写「（未填写内容）」")
	_chk(FlowSignature.text_of("display", ["(200,200,0)", "分数结算", "os-simsun", "life>=2"]) == "display((200,200,0),分数结算,os-simsun,life>=2)"
		and bool(FlowSignature.params_of("display")[2].get("opt", false)) and bool(FlowSignature.params_of("display")[3].get("opt", false)) and not bool(FlowSignature.params_of("display")[0].get("opt", false)),
		"FS12d display(位置，字符串，字体，解除条件)：四形参（字体/解除条件可留空，位置必填·m207）")
	var t12_p1: Dictionary = LevelState.parse_display_pos("(200,100,3)")
	var t12_p2: Dictionary = LevelState.parse_display_pos("（320，240，8）")
	var t12_p3: Dictionary = LevelState.parse_display_pos("100,50")
	var t12_p4: Dictionary = LevelState.parse_display_pos("中央")
	var t12_p5: Dictionary = LevelState.parse_display_pos("400,400,99")
	_chk(bool(t12_p1["ok"]) and float(t12_p1["x"]) == 200.0 and float(t12_p1["y"]) == 100.0 and int(t12_p1["anchor"]) == 3 and str(t12_p1["key"]) == "200.0,100.0,3"
		and bool(t12_p2["ok"]) and int(t12_p2["anchor"]) == 8 and float(t12_p2["x"]) == 320.0
		and bool(t12_p3["ok"]) and int(t12_p3["anchor"]) == 0
		and not bool(t12_p4["ok"]) and float(t12_p4["x"]) == 200.0 and float(t12_p4["y"]) == 200.0
		and bool(t12_p5["ok"]) and int(t12_p5["anchor"]) == 8,
		"FS12e display 位置解析：(x,y,锚点)／全角括号逗号／缺锚点=0／非法=场地中央 ok=false／锚点钳到 0~8")
	var t12_sz := Vector2(100.0, 20.0)
	_chk(LevelState.display_box_origin(Vector2(200, 200), t12_sz, 0) == Vector2(150, 190)
		and LevelState.display_box_origin(Vector2(200, 200), t12_sz, 8) == Vector2(200, 200)
		and LevelState.display_box_origin(Vector2(200, 200), t12_sz, 2) == Vector2(100, 200)
		and LevelState.display_box_origin(Vector2(200, 200), t12_sz, 4) == Vector2(100, 180)
		and LevelState.display_box_origin(Vector2(200, 200), t12_sz, 5) == Vector2(150, 180)
		and LevelState.display_box_origin(Vector2(200, 200), t12_sz, 6) == Vector2(200, 180)
		and LevelState.display_box_origin(Vector2(200, 200), t12_sz, 7) == Vector2(200, 190)
		and LevelState.display_box_origin(Vector2(200, 200), t12_sz, 1) == Vector2(150, 200)
		and LevelState.display_box_origin(Vector2(200, 200), t12_sz, 3) == Vector2(100, 190),
		"FS12f 字幕框锚点 0~8：锚点=字幕框的哪个点落在场地点上（0 中央／1 正上方／2 右上角／…／8 左上角）")
	_chk(LevelState.anchor_align_h(1) == 0 and LevelState.anchor_align_h(5) == 0 and LevelState.anchor_align_h(2) == 1 and LevelState.anchor_align_h(3) == 1
		and LevelState.anchor_align_h(4) == 1 and LevelState.anchor_align_h(6) == -1 and LevelState.anchor_align_h(7) == -1 and LevelState.anchor_align_h(8) == -1
		and LevelState.anchor_align_v(1) == -1 and LevelState.anchor_align_v(2) == -1 and LevelState.anchor_align_v(8) == -1
		and LevelState.anchor_align_v(3) == 0 and LevelState.anchor_align_v(7) == 0 and LevelState.anchor_align_v(4) == 1
		and LevelState.anchor_align_v(5) == 1 and LevelState.anchor_align_v(6) == 1,
		"FS12g 锚点对齐（新二 L1157：1、5 横排居中；3、7 竖排居中；2、3、4 靠右；4、5、6 靠下）")
	_chk(ContentFS.load_font("") == null and ContentFS.load_font("__no_such_font_zz__") == null,
		"FS12h 字体装载：留空/找不到=null（调用方回退默认字体并提示）")
	var t12_caster := RefCounted.new()
	var t12_r1: Array = EntityOps.resolve_for_script("self", t12_caster, null)
	var t12_r1b: Array = EntityOps.resolve_for_script("self()", t12_caster, null) ## 旧 () 写法兼容
	var t12_r2: Array = EntityOps.resolve_for_script("enemies", t12_caster, null)
	var t12_r3: Array = EntityOps.resolve_for_script("player", null, null)
	_chk(t12_r1.size() == 1 and is_same(t12_r1[0], t12_caster) and t12_r1b.size() == 1
		and t12_r2.is_empty() and t12_r3.is_empty(),
		"FS12i for 的遍历对象（m207 裁定4）：self/enemies/player=裸名命题变量（旧 () 写法兼容）；enemies=触发者的敌对一方（无战场=空，不崩）")
	var t12_dp: Array = FlowSignature.params_of("display")
	var t12_sl: Array = FlowSignature.params_of("setloot")
	var t12_dl: Array = FlowSignature.params_of("droploot")
	_chk(t12_dp.size() == 4 and str((t12_dp[3] as Dictionary).get("name", "")) == "解除条件"
		and t12_sl.size() == 4 and t12_dl.size() == 4
		and FlowSignature.OP_DOC.has("setloot") and FlowSignature.OP_DOC.has("droploot"),
		"FS12j display 第四参数=解除条件（新二 L1153·m207，留空=常驻）；setloot/droploot 已登记（角色流程物品相关·作者 20261224）")
	## ========== FS13【m206】节点图：语块由连线定／插入与断开／手动摆位／圆环落点／while ==========
	var t11_nodes: Array = []
	var t11_trig := FlowGraph.make_node("trig", Vector2(0, 0), "trig")
	FlowGraph.set_preset(t11_trig, "movetick")
	t11_nodes.append(t11_trig)
	var t11_b1 := FlowGraph.make_block(Vector2(340, 40), "b1", "if")
	(t11_b1["params"][1] as Dictionary)["value"] = "hp<50"
	t11_nodes.append(t11_b1)
	var t11_f1 := FlowGraph.make_node("func", Vector2(700, 100), "f1")
	FlowGraph.set_op(t11_f1, "toast")
	(t11_f1["params"][1] as Dictionary)["value"] = "低血量"
	t11_nodes.append(t11_f1)
	var t11_b2 := FlowGraph.make_block(Vector2(380, 130), "b2", "for")
	(t11_b2["params"][1] as Dictionary)["value"] = "enemies"
	t11_nodes.append(t11_b2)
	var t11_f3 := FlowGraph.make_node("func", Vector2(700, 300), "f3")
	FlowGraph.set_op(t11_f3, "damage")
	(t11_f3["params"][2] as Dictionary)["value"] = "1"
	t11_nodes.append(t11_f3)
	var t11_f4 := FlowGraph.make_node("func", Vector2(700, 400), "f4")
	FlowGraph.set_op(t11_f4, "print")
	(t11_f4["params"][1] as Dictionary)["value"] = "满血"
	t11_nodes.append(t11_f4)
	var t11_f2 := FlowGraph.make_node("func", Vector2(700, 500), "f2")
	FlowGraph.set_op(t11_f2, "bomb")
	(t11_f2["params"][1] as Dictionary)["value"] = "1"
	t11_nodes.append(t11_f2)
	(t11_b1["params"][0] as Dictionary)["from"] = "trig"
	(t11_f2["params"][0] as Dictionary)["from"] = "b1"
	var t11_ids := func(arr: Array) -> PackedStringArray:
		var o := PackedStringArray()
		for x in arr:
			o.append(str((x as Dictionary).get("id", "")))
		return o
	var t13_from := func(n: Dictionary) -> String:
		return str((n["params"][0] as Dictionary).get("from", "")) + ("@" + str((n["params"][0] as Dictionary).get("from_port", "")) if str((n["params"][0] as Dictionary).get("from_port", "")) != "" else "")
	_chk(FlowGraph.block_insert(t11_nodes, t11_b1, t11_f1, FlowGraph.PORT_BODY, 0) == 0
		and FlowGraph.block_insert(t11_nodes, t11_b1, t11_b2, FlowGraph.PORT_BODY, 1) == 1
		and FlowGraph.block_insert(t11_nodes, t11_b2, t11_f3, FlowGraph.PORT_BODY, 0) == 0
		and FlowGraph.block_insert(t11_nodes, t11_b1, t11_f4, FlowGraph.PORT_ELSE, 0) == 0,
		"FS13a 语块成员接入 block_insert（首位／链内位／嵌套语句）")
	_chk(t11_ids.call(FlowGraph.block_members(t11_nodes, "b1", FlowGraph.PORT_BODY)) == PackedStringArray(["f1", "b2"])
		and t11_ids.call(FlowGraph.block_members(t11_nodes, "b1", FlowGraph.PORT_ELSE)) == PackedStringArray(["f4"])
		and t11_ids.call(FlowGraph.block_members(t11_nodes, "b2", FlowGraph.PORT_BODY)) == PackedStringArray(["f3"])
		and t13_from.call(t11_f1) == "b1@body" and t13_from.call(t11_f4) == "b1@else",
		"FS13b 语块成员链（首节点接续自带语块起点标记）")
	_chk(str(FlowGraph.block_end(t11_nodes, "b1", FlowGraph.PORT_BODY).get("id", "")) == "b2"
		and str(FlowGraph.block_end(t11_nodes, "b1", FlowGraph.PORT_ELSE).get("id", "")) == "f4"
		and str(FlowGraph.block_end(t11_nodes, "b2", FlowGraph.PORT_BODY).get("id", "")) == "f3"
		and FlowGraph.block_end(t11_nodes, "f1", FlowGraph.PORT_BODY).is_empty(),
		"FS13c 语块终点=链尾成员（block_end；语句节点自己的出口不算）")
	var t11_m3: Dictionary = FlowGraph.membership(t11_nodes, t11_f3)
	_chk(str((t11_m3.get("blk", {}) as Dictionary).get("id", "")) == "b2" and str(t11_m3.get("port", "")) == FlowGraph.PORT_BODY
		and int(t11_m3.get("index", -1)) == 0 and FlowGraph.membership(t11_nodes, t11_f2).is_empty()
		and str(FlowGraph.membership(t11_nodes, t11_f4).get("port", "")) == FlowGraph.PORT_ELSE,
		"FS13d 块归属 membership（语块内任意深度／语句后的节点=不在语块内）")
	var t11_cmp: Dictionary = FlowGraph.compile(t11_nodes, "t11g")
	var t11_gs: FlowScript = t11_cmp.get("script")
	_chk((t11_cmp.get("errors", PackedStringArray()) as PackedStringArray).is_empty() and t11_gs != null
		and t11_gs.to_dict() == FlowScript.make("t11g", "movetick", {}, [t11_blk, {"op": "bomb", "args": ["1"]}]).to_dict(),
		"FS13e 节点图→脚本：语句节点递归编译（if{toast;for{damage}}else{print}→bomb）——错：%s" % "｜".join(PackedStringArray(t11_cmp.get("errors", []))))
	_chk(int(t11_f1.get("_chain_i", 0)) == 1 and str(t11_f1.get("_path", "")) == "语句节点 1「如果」内 "
		and FlowGraph.label(t11_f3) == "语句节点 1「如果」内 语句节点 2「循环」内 操作节点 1「damage」"
		and FlowGraph.label(t11_f4) == "语句节点 1「如果」否则 操作节点 1「print」"
		and FlowGraph.label(t11_f2) == "操作节点 2「bomb」" and FlowGraph.label(t11_b2) == "语句节点 1「如果」内 语句节点 2「循环」",
		"FS13f 编译后的节点名带路径（与 FlowScript 检查消息同一拼法——编辑器按它把红字落到节点）")
	var t11_re: Dictionary = FlowGraph.compile(FlowGraph.nodes_from_script(t11_gs), "t11g")
	var t11_res: FlowScript = t11_re.get("script")
	_chk(t11_res != null and t11_res.to_dict() == t11_gs.to_dict()
		and (t11_re.get("errors", PackedStringArray()) as PackedStringArray).is_empty(),
		"FS13g 反编译初值排版（仅迁移/无布局文件时用）：脚本→节点图→脚本 往返不变")
	var t11_dig := FlowGraph.semantic_digest(t11_nodes)
	var t13_w := FlowGraph.make_block(Vector2(900, 40), "w9", "while")
	(t13_w["params"][0] as Dictionary)["from"] = "f2"
	(t13_w["params"][1] as Dictionary)["value"] = "graze<3"
	var t13_wback: Array = FlowScriptStore.nodes_from_plain(FlowScriptStore.nodes_to_plain([t13_w]))
	_chk(FlowGraph.semantic_digest(FlowScriptStore.nodes_from_plain(FlowScriptStore.nodes_to_plain(t11_nodes))) == t11_dig
		and FlowGraph.block_kind_of(t13_w) == "while" and str(t13_w.get("title", "")) == "当…时（while）"
		and FlowGraph.block_regions(t13_w) == ([FlowGraph.PORT_BODY] as Array)
		and t13_wback.size() == 1 and FlowGraph.block_kind_of(t13_wback[0]) == "while",
		"FS13h 存盘形态往返保留语句种类与语块起点标记；while 语句节点：种类/标题/只有一个语块")
	t11_nodes.append(t13_w)
	_chk(t13_from.call(t13_w) == "f2" and FlowGraph.block_insert(t11_nodes, t13_w, t13_w, FlowGraph.PORT_BODY) == -1
		and FlowGraph.block_insert(t11_nodes, t11_b1, t11_b1, FlowGraph.PORT_BODY) == -1
		and FlowGraph.block_insert(t11_nodes, t11_b2, t11_b1, FlowGraph.PORT_BODY) == -1,
		"FS13i 拒绝：语句节点放进自己的语块／祖先语块")
	FlowGraph.detach_node(t11_nodes, t11_f1)
	_chk(t13_from.call(t11_f1) == "" and t13_from.call(t11_b2) == ""
		and FlowGraph.block_members(t11_nodes, "b1", FlowGraph.PORT_BODY).is_empty()
		and t11_ids.call(FlowGraph.block_members(t11_nodes, "b2", FlowGraph.PORT_BODY)) == PackedStringArray(["f3"]),
		"FS13j 摘下节点只断不接：自己的接续与原下游的接续一并清空，下游**不会**被接到上游（作者 20261219）")
	_chk(FlowGraph.block_insert(t11_nodes, t11_b1, t11_f1, FlowGraph.PORT_BODY, 0) == 0
		and FlowGraph.block_insert(t11_nodes, t11_b1, t11_b2, FlowGraph.PORT_BODY, 1) == 1
		and (FlowGraph.compile(t11_nodes, "x").get("errors", PackedStringArray()) as PackedStringArray).is_empty(),
		"FS13k 复位后编译零错")
	var t13_f5 := FlowGraph.make_node("func", Vector2(900, 900), "f5")
	FlowGraph.set_op(t13_f5, "toast")
	(t13_f5["params"][1] as Dictionary)["value"] = "x"
	t11_nodes.append(t13_f5)
	_chk(FlowGraph.insert_after(t11_nodes, t11_f1, "", t13_f5) and t13_from.call(t13_f5) == "f1" and t13_from.call(t11_b2) == "f5"
		and t11_ids.call(FlowGraph.block_members(t11_nodes, "b1", FlowGraph.PORT_BODY)) == PackedStringArray(["f1", "f5", "b2"]),
		"FS13l insert_after：新节点接在指定上游之后，上游原来的下游改接在它后面")
	_chk(FlowGraph.insert_after(t11_nodes, t11_b1, FlowGraph.PORT_ELSE, t13_f5) and t13_from.call(t13_f5) == "b1@else"
		and t13_from.call(t11_b2) == ""
		and t11_ids.call(FlowGraph.block_members(t11_nodes, "b1", FlowGraph.PORT_BODY)) == PackedStringArray(["f1"])
		and t11_ids.call(FlowGraph.block_members(t11_nodes, "b1", FlowGraph.PORT_ELSE)) == PackedStringArray(["f5", "f4"]),
		"FS13m 插到别处=原位只断不接（原下游留空，不补接）")
	_chk(FlowGraph.set_end(t11_nodes, t11_b1, t13_f5, FlowGraph.PORT_ELSE) and t13_from.call(t11_f4) == ""
		and t11_ids.call(FlowGraph.block_members(t11_nodes, "b1", FlowGraph.PORT_ELSE)) == PackedStringArray(["f5"]),
		"FS13n set_end：已是成员=它之后的成员断开（它成为语块终点）")
	_chk(FlowGraph.set_end(t11_nodes, t11_b2, t11_f4, FlowGraph.PORT_BODY) and t13_from.call(t11_f4) == "f3"
		and t11_ids.call(FlowGraph.block_members(t11_nodes, "b2", FlowGraph.PORT_BODY)) == PackedStringArray(["f3", "f4"]),
		"FS13o set_end：不是成员=接到当前末位之后")
	_chk(FlowGraph.set_end(t11_nodes, t11_b1, t11_b2, FlowGraph.PORT_BODY) and t13_from.call(t11_b2) == "f1"
		and t11_ids.call(FlowGraph.block_members(t11_nodes, "b1", FlowGraph.PORT_BODY)) == PackedStringArray(["f1", "b2"]),
		"FS13p set_end：语句节点可接到外层语块末位（它自己的语块成员不动）")
	_chk(not FlowGraph.set_end(t11_nodes, t11_b1, t11_b1, FlowGraph.PORT_BODY) and not FlowGraph.set_end(t11_nodes, t11_b2, t11_b1, FlowGraph.PORT_BODY)
		and not FlowGraph.insert_after(t11_nodes, t11_f3, "", t11_b2) and not FlowGraph.insert_after(t11_nodes, t11_f1, "", t11_f1),
		"FS13q 拒绝：自己当自己的终点／把外层语句放进内层语块／上游==自己")
	FlowGraph.block_layout(t11_nodes, t11_b1)
	var t13_rs: Dictionary = FlowGraph.block_rects(t11_nodes, t11_b1)
	var t13_fr: Rect2 = t13_rs["frame"]
	var t13_body: Dictionary = t13_rs["body"]
	var t13_else: Dictionary = t13_rs["else"]
	_chk(t13_fr.size.x >= FlowGraph.BLK_W and t13_fr.position == Vector2(340, 40)
		and (t13_body["frame"] as Rect2).encloses(FlowGraph.node_rect(t11_f1, t11_nodes))
		and (t13_body["frame"] as Rect2).encloses(FlowGraph.node_rect(t11_b2, t11_nodes))
		and (t13_else["frame"] as Rect2).encloses(FlowGraph.node_rect(t13_f5, t11_nodes))
		and (t13_else["frame"] as Rect2).position.y > (t13_body["frame"] as Rect2).end.y
		and (t13_body["end"] as Vector2).x > (t13_body["start"] as Vector2).x
		and (t13_else["end"] as Vector2).x > (t13_else["start"] as Vector2).x
		and (t13_else["start"] as Vector2).y > (t13_body["end"] as Vector2).y,
		"FS13r 语句节点矩形表：外框/语块框包住成员；「否则」在「则」下方；每个语块有起点/终点圆心")
	var t13_pos0 := {}
	for t13_n0 in t11_nodes:
		t13_pos0[str(t13_n0["id"])] = t13_n0["pos"]
	t11_f1["pos"] = Vector2(1500, 700)
	var t13_moved: Array = []
	for t13_n1 in t11_nodes:
		if str(t13_n1["id"]) != "f1" and t13_n1["pos"] != t13_pos0[str(t13_n1["id"])]:
			t13_moved.append(str(t13_n1["id"]))
	var t13_fr2: Rect2 = FlowGraph.block_rects(t11_nodes, t11_b1)["frame"]
	_chk(t13_moved.is_empty() and t13_fr2.end.x >= 1500.0 + FlowGraph.NODE_W and t13_fr2.end.y >= 700.0 + FlowGraph.plain_h(t11_f1)
		and t13_fr2.position == Vector2(340, 40),
		"FS13s 手动摆位：挪一个成员只改它自己的坐标（别的节点一个都不动），外框随它延展——实测动了 %s" % str(t13_moved))
	var t13_st: Vector2 = (FlowGraph.block_rects(t11_nodes, t11_b1)["body"] as Dictionary)["start"]
	var t13_en: Vector2 = (FlowGraph.block_rects(t11_nodes, t11_b1)["else"] as Dictionary)["end"]
	var t13_op := Vector2(340.0 + FlowGraph.BLK_W / 2.0, 44.0)
	var t13_r1: Dictionary = FlowGraph.ring_drop_target(t11_nodes, t13_st, "")
	var t13_r2: Dictionary = FlowGraph.ring_drop_target(t11_nodes, t13_en, "")
	var t13_r3: Dictionary = FlowGraph.ring_drop_target(t11_nodes, t13_op, "")
	_chk(str(t13_r1.get("kind", "")) == "start" and str(t13_r1.get("port", "")) == "body"
		and str(t13_r2.get("kind", "")) == "end" and str(t13_r2.get("port", "")) == "else"
		and str(t13_r3.get("kind", "")) == "open" and str(t13_r3.get("port", "")) == "body"
		and str((t13_r3.get("blk", {}) as Dictionary).get("id", "")) == "b1"
		and FlowGraph.ring_drop_target(t11_nodes, Vector2(5000, 5000), "").is_empty()
		and FlowGraph.ring_drop_target(t11_nodes, t13_st, "b1").is_empty(),
		"FS13t 圆环落点：语块起点/终点/顶部开口（=第一个语块）；空白处=无；拖语句节点时自己的圆环不算")
	var t13_pos1 := {}
	for t13_n2 in t11_nodes:
		t13_pos1[str(t13_n2["id"])] = t13_n2["pos"]
	FlowGraph.block_shift(t11_nodes, t11_b1, Vector2(30, 20))
	var t13_sh_bad: Array = []
	for t13_n3 in t11_nodes:
		var t13_id3 := str(t13_n3["id"])
		var t13_is_mem: bool = t13_id3 in ["b1", "f1", "b2", "f3", "f4", "f5"]
		var t13_d: Vector2 = (t13_n3["pos"] as Vector2) - (t13_pos1[t13_id3] as Vector2)
		if (t13_is_mem and t13_d != Vector2(30, 20)) or (not t13_is_mem and t13_d != Vector2.ZERO):
			t13_sh_bad.append(t13_id3)
	_chk(t13_sh_bad.is_empty(), "FS13u 整块平移：语句节点与语块内全部成员（含嵌套）一起动，语块外的不动——异常 %s" % str(t13_sh_bad))
	FlowGraph.set_block_kind(t11_nodes, t11_b1, "for")
	_chk(FlowGraph.block_regions(t11_b1) == ([FlowGraph.PORT_BODY] as Array) and t13_from.call(t13_f5) == ""
		and str(t11_b1.get("title", "")) == "循环（for）" and str((t11_b1["params"][1] as Dictionary).get("name", "")) == "遍历"
		and t13_from.call(t11_b1) == "trig" and t13_from.call(t11_f2) == "b1" and t13_from.call(t13_w) == "f2",
		"FS13v if→for：没有「否则」语块——原成员留在原处、接续断开；语句前接续保留")
	FlowGraph.set_block_kind(t11_nodes, t11_b1, "while")
	_chk(FlowGraph.block_kind_of(t11_b1) == "while" and str((t11_b1["params"][1] as Dictionary).get("name", "")) == "条件"
		and str((t11_b1["params"][1] as Dictionary).get("value", "")) == ""
		and str(t11_b1.get("title", "")) == "当…时（while）" and FlowGraph.block_regions(t11_b1).size() == 1,
		"FS13w for→while：括号换成「条件」（不同名的已填值不带过去）；只有一个语块")
	var t13_se: Array = []
	var t13_tr2 := FlowGraph.make_node("trig", Vector2.ZERO, "trig")
	FlowGraph.set_preset(t13_tr2, "movetick")
	var t13_g1 := FlowGraph.make_node("func", Vector2(300, 0), "g1")
	FlowGraph.set_op(t13_g1, "toast")
	(t13_g1["params"][0] as Dictionary)["from"] = "trig"
	(t13_g1["params"][0] as Dictionary)["from_port"] = "body"
	t13_se.append("｜".join(PackedStringArray(FlowGraph.compile([t13_tr2, t13_g1], "x").get("errors", []))))
	var t13_b9 := FlowGraph.make_block(Vector2(300, 0), "b9", "for")
	(t13_b9["params"][0] as Dictionary)["from"] = "trig"
	var t13_g2 := FlowGraph.make_node("func", Vector2(700, 0), "g2")
	FlowGraph.set_op(t13_g2, "toast")
	(t13_g2["params"][0] as Dictionary)["from"] = "b9"
	(t13_g2["params"][0] as Dictionary)["from_port"] = "else"
	t13_se.append("｜".join(PackedStringArray(FlowGraph.compile([t13_tr2, t13_b9, t13_g2], "x").get("errors", []))))
	var t13_b10 := FlowGraph.make_block(Vector2(300, 300), "b10", "if")
	t13_se.append("｜".join(PackedStringArray(FlowGraph.compile([t13_tr2, t13_b10], "x").get("errors", []))))
	var t13_b11 := FlowGraph.make_block(Vector2(300, 0), "b11", "while")
	(t13_b11["params"][0] as Dictionary)["from"] = "trig"
	(t13_b11["params"][1] as Dictionary)["value"] = "graze<3"
	var t13_g3 := FlowGraph.make_node("func", Vector2(700, 0), "g3")
	FlowGraph.set_op(t13_g3, "graze")
	var t13_set4: Array = [t13_tr2, t13_b11, t13_g3]
	FlowGraph.block_insert(t13_set4, t13_b11, t13_g3, FlowGraph.PORT_BODY, 0)
	var t13_c4: Dictionary = FlowGraph.compile(t13_set4, "x")
	var t13_s4: FlowScript = t13_c4.get("script")
	t13_se.append("｜".join(PackedStringArray(t13_c4.get("errors", []))))
	_chk(t13_se.size() == 4 and str(t13_se[0]).contains("操作节点「toast」的接续带了语块出口「则」，但上游不是语句节点")
		and str(t13_se[1]).contains("接到了语句节点的「否则」口，但「循环」语句没有这个语块")
		and str(t13_se[2]).contains("语句节点「如果」未接入接续链") and str(t13_se[2]).contains("或把它拖到某个语块的「起点」圆环／顶部开口")
		and str(t13_se[3]) == "" and t13_s4 != null and t13_s4.op_text(0) == "while(graze<3){graze()}"
		and FlowGraph.label(t13_b11) == "语句节点 1「当…时」",
		"FS13x 结构错（新措辞）+ while 语句节点编译——实测 %s" % " ‖ ".join(PackedStringArray(t13_se)))

		## ========== FS14【m208】数据节点（q 查询/op 运算/cst 常量）＋递归表达式编译＋choices ==========
	var t14_q: Dictionary = FlowGraph.make_node("q", Vector2(0, 0), "q1")
	var t14_op: Dictionary = FlowGraph.make_node("op", Vector2(0, 0), "o1")
	var t14_c: Dictionary = FlowGraph.make_node("cst", Vector2(0, 0), "c1")
	_chk(str(t14_q.get("out_dtype")) == "num" and str(t14_op.get("out_dtype")) == "num"
		and FlowGraph.node_rect(t14_q).size.x == FlowGraph.WEDGE_W
		and str(FlowGraph.query_zh("life")).ends_with("残机数量") and FlowGraph.QUERY_ITEMS.size() >= 24,
		"FS14a 数据节点三件（q 查询/op 运算/cst 常量）：out_dtype=num、楔形宽、查询目录（分类中文名·24+ 项）")
	(t14_q["params"][0] as Dictionary)["value"] = "life"
	(t14_op["params"][0] as Dictionary)["value"] = "3"
	(t14_op["params"][1] as Dictionary)["value"] = "*"
	(t14_op["params"][2] as Dictionary)["value"] = "10"
	(t14_c["params"][0] as Dictionary)["value"] = "self"
	var t14_errs: Array = []
	_chk(FlowGraph.expr_of(t14_q, {}, t14_errs, 0) == "life" and FlowGraph.expr_of(t14_op, {}, t14_errs, 0) == "(3 * 10)"
		and FlowGraph.expr_of(t14_c, {}, t14_errs, 0) == "self",
		"FS14b expr_of：q=目录键、op=括号包裹运算式、cst=原样文本（self 裸名）")
	## 嵌套递归：op 的左操作数接 q（from 线）→展开=「(life * 10)」
	(t14_op["params"][0] as Dictionary)["from"] = "q1"
	var t14_by := {"q1": t14_q}
	_chk(FlowGraph.expr_of(t14_op, t14_by, t14_errs, 0) == "(life * 10)",
		"FS14c expr_of 递归：值槽外供线=取上游数据节点的表达式（op 左=q(life)→(life * 10)）")
	var t14_prop: Dictionary = FlowGraph.make_node("prop", Vector2(0, 0), "p1")
	((t14_prop["params"][0] as Dictionary))["from"] = "o1"
	(t14_prop["params"][1] as Dictionary)["value"] = ">="
	(t14_prop["params"][2] as Dictionary)["value"] = "50"
	var t14_by2 := {"o1": t14_op, "q1": t14_q} ## 递归链全环境：prop→op→q
	_chk(FlowGraph.expr_of(t14_prop, t14_by2, t14_errs, 0) == "((life * 10) >= 50)",
		"FS14d 命题嵌套递归：左式=运算节点输出→((life * 10) >= 50)")
	var t14_stop: Array = FlowSignature.params_of("stop")
	var t14_has_ch: bool = false
	for t14_sp in t14_stop:
		if (t14_sp as Dictionary).has("choices"):
			t14_has_ch = true
	_chk(t14_has_ch and (FlowGraph.prop_params()[1] as Dictionary).has("choices"),
		"FS14e choices 元数据：stop 方向轴/命题比较符带下拉目录（列式选取）")
	## ========== FS15【m209】检索器/取参/列表/取位 ＋ @token 编译 ＋ tc/tc_ 语境 ＋ 解除条件 prop ==========
	var t15_qury: Dictionary = FlowGraph.make_node("qury", Vector2(0, 0), "qr1")
	var t15_uby: Dictionary = FlowGraph.make_node("uby", Vector2(0, 0), "ub1")
	var t15_lget: Dictionary = FlowGraph.make_node("lget", Vector2(0, 0), "lg1")
	var t15_nth: Dictionary = FlowGraph.make_node("nth", Vector2(0, 0), "nt1")
	var t15_ch_ok: bool = true
	for t15_kv in [["qury", t15_qury, FlowGraph.SHAPE_ENT], ["uby", t15_uby, "num"], ["lget", t15_lget, "list"], ["nth", t15_nth, FlowGraph.SHAPE_ENT]]: ## 【m210】检索器/取位=单实体
		if str((t15_kv[1] as Dictionary).get("out_dtype")) != str(t15_kv[2]):
			t15_ch_ok = false
	var t15_pair: bool = typeof((t15_qury["params"][1] as Dictionary).get("choices", [])) == TYPE_ARRAY \
		and typeof(((t15_qury["params"][1] as Dictionary)["choices"] as Array)[0]) == TYPE_ARRAY
	_chk(t15_ch_ok and t15_pair and FlowGraph.TYPE_TITLE.has("qury"),
		"FS15a 四新节点（qury/uby/lget/nth）：out_dtype（【m210】检索器/取位=单实体 ent）与目录 choices 双列（键,中文名）")
	(t15_qury["params"][0] as Dictionary)["value"] = "self"
	(t15_qury["params"][1] as Dictionary)["value"] = "first"
	(t15_qury["params"][2] as Dictionary)["value"] = "1"
	(t15_uby["params"][0] as Dictionary)["value"] = "7"
	(t15_uby["params"][1] as Dictionary)["value"] = "hp"
	(t15_lget["params"][0] as Dictionary)["value"] = "chara"
	(t15_lget["params"][1] as Dictionary)["value"] = "&"
	(t15_lget["params"][2] as Dictionary)["value"] = "bullet"
	(t15_nth["params"][0] as Dictionary)["value"] = "chara"
	(t15_nth["params"][1] as Dictionary)["value"] = "2"
	var t15_errs: Array = []
	_chk(FlowGraph.expr_of(t15_qury, {}, t15_errs, 0) == "@qury(self,first,1)"
		and FlowGraph.expr_of(t15_uby, {}, t15_errs, 0) == "@uby(7,hp)"
		and FlowGraph.expr_of(t15_lget, {}, t15_errs, 0) == "@lget(chara,&,bullet)"
		and FlowGraph.expr_of(t15_nth, {}, t15_errs, 0) == "@nth(chara,2)",
		"FS15b expr_of @token：qury/uby/lget/nth 展开检索记号（运行时宿主解析）")
	((t15_nth["params"][0] as Dictionary))["from"] = "lg1" ## 列表侧接 lget（嵌套）
	var t15_by := {"lg1": t15_lget}
	_chk(FlowGraph.expr_of(t15_nth, t15_by, t15_errs, 0) == "@nth(@lget(chara,&,bullet),2)",
		"FS15c expr_of 嵌套：nth 列表侧外供线=上游 lget 记号")
	var t15_disp: Array = FlowSignature.params_of("display")
	var t15_dc_prop: bool = false
	for t15_dp in t15_disp:
		if str((t15_dp as Dictionary).get("name", "")) == "解除条件":
			t15_dc_prop = FlowSignature.dtype_of(t15_dp) == "prop"
	var t15_cls: Array = FlowSignature.params_of("totarget")
	var t15_cc_prop: bool = false
	for t15_cp in t15_cls:
		if str((t15_cp as Dictionary).get("name", "")) == "条件":
			t15_cc_prop = FlowSignature.dtype_of(t15_cp) == "prop"
	_chk(t15_dc_prop and t15_cc_prop,
		"FS15d 解除条件/命题形参 dtype=prop（三角口·可由命题节点拉线——白色 W 口实锤修复）")
	var t15_cf := ChapterFlow.new()
	var t15_ctx0: Dictionary = t15_cf.chapter_ctx()
	t15_cf.frames = 12
	t15_cf.tc_anchor = 6
	var t15_ctx: Dictionary = t15_cf.chapter_ctx()
	_chk(int(t15_ctx0.get("tc", -1)) == 0 and absf(float(t15_ctx.get("tc", -1)) - 6.0) < 0.001
		and absf(float(t15_ctx.get("tc_", -1)) - 1.0) < 0.001 and float(t15_ctx.get("t_field", -1)) == 12.0,
		"FS15e chapter_ctx：tc=章内帧 6、tc_=事件帧 1（TICK_FRAMES=6）、t_field=决斗帧 12")
	var t15_keys := {}
	for t15_it in FlowGraph.QUERY_ITEMS:
		t15_keys[str((t15_it as Array)[0])] = str((t15_it as Array)[1])
	_chk(t15_keys.has("tc") and t15_keys.has("tc_") and t15_keys.has("t_field")
		and t15_keys.has("uid") and t15_keys.has("spell_sender")
		and str(t15_keys["tc_"]).begins_with("场地·"),
		"FS15f 查询目录：tc/tc_/t_field/uid/spell_sender 入册（按所属分类前缀）")
	## ===== FS16【m210·作者 20261226】数值形参／选择器目录与单复数形状／向导目录说明／否则如果／落盘 =====
	## FS16a 倍乘伤害等数值形参：dtype=num（方口——数字节点可拉线；表达式求值）
	var t16_num_ok := true
	var t16_num_bad := ""
	for t16_pair in [["setdamage", "数值"], ["damage", "数值"], ["setresource", "数量"], ["itemget", "范围"], ["setspeed", "数字"], ["setdanmakurate", "数字"]]:
		var t16_found := false
		for t16_sp in FlowSignature.params_of(str(t16_pair[0])):
			if str((t16_sp as Dictionary).get("name", "")) == str(t16_pair[1]):
				t16_found = FlowSignature.dtype_of(t16_sp) == "num"
		if not t16_found:
			t16_num_bad += "%s·%s " % [str(t16_pair[0]), str(t16_pair[1])]
		t16_num_ok = t16_num_ok and t16_found
	_chk(t16_num_ok, "FS16a 数值形参 dtype=num：倍乘伤害/伤害/资源数量/磁吸半径/速度/弹幕事件帧率（异常：%s）" % t16_num_bad)
	## FS16b 全部「角色选择器」形参=向导选取（wizard:selector）；ruleset 目标值=泛型口
	var t16_wiz_n := 0
	var t16_wiz_bad := ""
	var t16_rs_any := false
	for t16_op in FlowSignature.SIGNATURES.keys():
		for t16_sp2 in FlowSignature.params_of(str(t16_op)):
			if str((t16_sp2 as Dictionary).get("type", "")) == "entity":
				t16_wiz_n += 1
				if str((t16_sp2 as Dictionary).get("wizard", "")) != "selector":
					t16_wiz_bad += "%s·%s " % [str(t16_op), str((t16_sp2 as Dictionary).get("name", ""))]
			if str(t16_op) == "ruleset" and str((t16_sp2 as Dictionary).get("name", "")) == "目标值":
				t16_rs_any = FlowSignature.dtype_of(t16_sp2) == "any"
	_chk(t16_wiz_n >= 12 and t16_wiz_bad == "" and t16_rs_any,
		"FS16b 角色选择器形参 %d 处全部=向导选取（异常：%s）；ruleset 目标值=泛型口" % [t16_wiz_n, t16_wiz_bad])
	var t16_sd := FlowGraph._slot_dict({"name": "目标", "kind": "value", "type": "entity", "wizard": "selector", "opt": true}, {})
	_chk(str(t16_sd.get("wizard", "")) == "selector" and bool(t16_sd.get("opt", false)) and FlowSignature.dtype_of(t16_sd) == "list",
		"FS16c _slot_dict 透传 wizard/opt；entity 槽 dtype=list")
	## FS16d 选择器目录：15 项；单数=ent、复数=list；裸名不带括号；函数式带括号/命题/类型
	var t16_sel_ok := FlowGraph.SELECTORS.size() == 15 \
		and str(FlowGraph.selector_meta("closest")["shape"]) == FlowGraph.SHAPE_ENT \
		and str(FlowGraph.selector_meta("enemies")["shape"]) == "list" \
		and FlowGraph.selector_shape("iterate") == "list" and FlowGraph.selector_shape("player") == FlowGraph.SHAPE_ENT \
		and FlowGraph.selector_shape("nope") == "list" and FlowGraph.selector_shape("") == "list" \
		and FlowGraph.selector_text("self", "", "") == "self" and FlowGraph.selector_text("player()", "", "") == "player" \
		and FlowGraph.selector_text("enemies", "", "") == "enemies" \
		and FlowGraph.selector_text("closest", "", "") == "closest()" and FlowGraph.selector_text("Boss()", "", "") == "boss()" \
		and FlowGraph.selector_text("iterate", "hp>1", "") == "iterate(hp>1)" \
		and FlowGraph.selector_text("geniterate", "hp>1", "Private") == "geniterate(hp>1,private)" \
		and FlowGraph.selector_bare("enemy") and not FlowGraph.selector_bare("closest") \
		and FlowGraph.selector_choices().size() == 15 and str((FlowGraph.selector_choices()[1] as Array)[1]).begins_with("单数·")
	_chk(t16_sel_ok, "FS16d 选择器目录 15 项：单数=单实体/复数=列表；裸名 self/player/enemy/enemies；closest()/iterate(命题)/geniterate(命题,类型)")
	## FS16e 形状兼容：单实体↔数字互通；单实体→列表口；列表不能接单数口
	var t16_shape_ok := FlowGraph.shape_ok("ent", "num") and FlowGraph.shape_ok("num", "ent") \
		and FlowGraph.shape_ok("ent", "list") and not FlowGraph.shape_ok("list", "ent") \
		and not FlowGraph.shape_ok("num", "str") and not FlowGraph.shape_ok("list", "num") \
		and FlowGraph.shape_ok("any", "str") and FlowGraph.shape_ok("prop", "prop") and not FlowGraph.shape_ok("prop", "num")
	_chk(t16_shape_ok, "FS16e shape_ok：单实体↔数字互通／单实体可接列表口／列表不可接单数口／泛型通配")
	## FS16f 输出形状推断：选择器节点按种类；检索器/取位=单实体；列表运算按规则；常量随目标
	var t16_tsel := FlowGraph.make_node("tsel", Vector2.ZERO, "s1")
	var t16_ts_ps: Array = t16_tsel["params"]
	var t16_oshape := FlowGraph.out_shape(t16_tsel) == FlowGraph.SHAPE_ENT and str(t16_tsel.get("out_dtype")) == FlowGraph.SHAPE_ENT
	(t16_ts_ps[0] as Dictionary)["value"] = "enemies"
	t16_oshape = t16_oshape and FlowGraph.out_shape(t16_tsel) == "list"
	(t16_ts_ps[0] as Dictionary)["value"] = "iterate"
	(t16_ts_ps[1] as Dictionary)["value"] = "hp>1"
	t16_oshape = t16_oshape and FlowGraph.out_shape(t16_tsel) == "list" \
		and FlowGraph.expr_of(t16_tsel, {}, [], 0) == "iterate(hp>1)" and t16_ts_ps.size() == 3 \
		and str((t16_ts_ps[1] as Dictionary).get("dtype")) == "prop" \
		and str(((t16_ts_ps[0] as Dictionary).get("wizard", ""))) == "selector"
	var t16_q := FlowGraph.make_node("q", Vector2.ZERO, "q1")
	var t16_prop := FlowGraph.make_node("prop", Vector2.ZERO, "p1")
	var t16_qury := FlowGraph.make_node("qury", Vector2.ZERO, "qr1")
	var t16_nth := FlowGraph.make_node("nth", Vector2.ZERO, "n1")
	var t16_lget := FlowGraph.make_node("lget", Vector2.ZERO, "lg1")
	var t16_cst := FlowGraph.make_node("cst", Vector2.ZERO, "c1")
	var t16_by := {"s1": t16_tsel, "q1": t16_q}
	(t16_ts_ps[0] as Dictionary)["value"] = "closest"
	(t16_ts_ps[1] as Dictionary)["value"] = ""
	((t16_lget["params"] as Array)[1] as Dictionary)["value"] = "&"
	((t16_lget["params"] as Array)[2] as Dictionary)["from"] = "s1" ## 右侧=单数选择器（在 hp>1 的角色里选最近的一个）
	var t16_oshape2 := FlowGraph.out_shape(t16_q) == "num" and FlowGraph.out_shape(t16_prop) == "prop" \
		and FlowGraph.out_shape(t16_qury) == FlowGraph.SHAPE_ENT and FlowGraph.out_shape(t16_nth) == FlowGraph.SHAPE_ENT \
		and FlowGraph.out_shape(t16_lget, t16_by) == FlowGraph.SHAPE_ENT and FlowGraph.lget_shape(t16_lget, t16_by) == FlowGraph.SHAPE_ENT
	((t16_lget["params"] as Array)[1] as Dictionary)["value"] = "+"
	t16_oshape2 = t16_oshape2 and FlowGraph.out_shape(t16_lget, t16_by) == "list"
	((t16_lget["params"] as Array)[0] as Dictionary)["from"] = "q1" ## 左侧=q（数字=单个编号）
	((t16_lget["params"] as Array)[1] as Dictionary)["value"] = "-"
	t16_oshape2 = t16_oshape2 and FlowGraph.out_shape(t16_lget, t16_by) == FlowGraph.SHAPE_ENT
	((t16_lget["params"] as Array)[1] as Dictionary)["value"] = "pair"
	t16_oshape2 = t16_oshape2 and FlowGraph.out_shape(t16_lget, t16_by) == "list"
	t16_cst["out_dtype"] = "str"
	t16_oshape2 = t16_oshape2 and FlowGraph.out_shape(t16_cst) == "str" and FlowGraph.slot_shape(t16_ts_ps[0], t16_by) == FlowGraph.SHAPE_ENT
	_chk(t16_oshape and t16_oshape2, "FS16f 输出形状：选择器按种类单/复数；检索器·取位=单实体；交集遇单值/差集两侧单值=单实体；合并/拼接=列表")
	## FS16g 查询目录逐项说明（向导右栏）＋向导槽
	var t16_desc_bad := ""
	for t16_it in FlowGraph.QUERY_ITEMS:
		if str(FlowGraph.query_desc(str((t16_it as Array)[0]))) == "":
			t16_desc_bad += str((t16_it as Array)[0]) + " "
	var t16_q_wiz := str(((t16_q["params"] as Array)[0] as Dictionary).get("wizard", "")) == "query"
	_chk(t16_desc_bad == "" and FlowGraph.QUERY_ITEMS.size() == 27 and t16_q_wiz ## 【m212】+directc=27
		and str(((t16_qury["params"] as Array)[0] as Dictionary).get("wizard", "")) == "selector",
		"FS16g 查询目录 %d 项逐项有说明（缺：%s）；查询/选择器槽=向导" % [FlowGraph.QUERY_ITEMS.size(), t16_desc_bad])
	## FS16h 否则如果：编译=嵌套 if（数据/执行器零改动）；预览连写 elseif；反编译展平；往返不变
	var t16_trig := FlowGraph.make_node("trig", Vector2.ZERO, "trig")
	FlowGraph.set_preset(t16_trig, "movetick")
	var t16_blk := FlowGraph.make_block(Vector2(300, 0), "blk1", "if")
	(t16_blk["params"][1] as Dictionary)["value"] = "hp<50"
	FlowGraph.set_eif_count([], t16_blk, 2)
	var t16_bps: Array = t16_blk["params"]
	(t16_bps[2] as Dictionary)["value"] = "hp<80"
	(t16_bps[3] as Dictionary)["value"] = "hp<100"
	var t16_ops := []
	for t16_spec in [["a", "toast", "低", "body"], ["b", "print", "中", "eif1"], ["c", "toast", "高", "eif2"], ["d", "toast", "满", "else"]]:
		var t16_fn := FlowGraph.make_node("func", Vector2.ZERO, str(t16_spec[0]))
		FlowGraph.set_op(t16_fn, str(t16_spec[1]))
		((t16_fn["params"] as Array)[1] as Dictionary)["value"] = str(t16_spec[2])
		((t16_fn["params"] as Array)[0] as Dictionary)["from"] = "blk1"
		((t16_fn["params"] as Array)[0] as Dictionary)["from_port"] = str(t16_spec[3])
		t16_ops.append(t16_fn)
	((t16_blk["params"] as Array)[0] as Dictionary)["from"] = "trig"
	var t16_nodes: Array = [t16_trig, t16_blk]
	t16_nodes.append_array(t16_ops)
	var t16_cmp: Dictionary = FlowGraph.compile(t16_nodes, "t16_eif")
	var t16_sc: FlowScript = t16_cmp.get("script")
	var t16_eif_ok: bool = t16_sc != null and (t16_cmp.get("errors", PackedStringArray()) as PackedStringArray).is_empty() \
		and str(t16_sc.ops[0]["op"]) == "if" and str((t16_sc.ops[0]["args"] as Array)[0]) == "hp<50" \
		and (t16_sc.ops[0]["else"] as Array).size() == 1
	var t16_in: Dictionary = (t16_sc.ops[0]["else"] as Array)[0] if (t16_sc != null and (t16_sc.ops[0]["else"] as Array).size() == 1) else {}
	t16_eif_ok = t16_eif_ok and str(t16_in.get("op", "")) == "if" and str((t16_in.get("args", []) as Array)[0]) == "hp<80" \
		and ((t16_in.get("else", []) as Array).size() == 1) and str((((t16_in["else"] as Array)[0] as Dictionary).get("args", []) as Array)[0]) == "hp<100"
	t16_eif_ok = t16_eif_ok and t16_sc.errors().is_empty() and t16_sc.warnings().is_empty() \
		and t16_sc.op_text(0) == "if(hp<50){toast(低)}elseif(hp<80){print(中)}elseif(hp<100){toast(高)}else{toast(满)}" \
		and FlowScript.ops_text(t16_sc.ops) == t16_sc.op_text(0)
	_chk(t16_eif_ok, "FS16h 否则如果编译=否则里只有一个如果的嵌套；预览连写 elseif——实测 %s" % (t16_sc.op_text(0) if t16_sc != null else "无脚本"))
	var t16_nodes2: Array = FlowGraph.nodes_from_script(t16_sc)
	var t16_blk2: Dictionary = {}
	for t16_n2 in t16_nodes2:
		if FlowGraph.is_block_node(t16_n2):
			t16_blk2 = t16_n2
	var t16_regs: Array = FlowGraph.block_regions(t16_blk2)
	var t16_m_ok := t16_regs == [FlowGraph.PORT_BODY, "eif1", "eif2", FlowScript.BODY_ELSE]
	for t16_rp in [["body", "toast"], ["eif1", "print"], ["eif2", "toast"], ["else", "toast"]]:
		var t16_ms: Array = FlowGraph.block_members(t16_nodes2, str(t16_blk2.get("id", "")), str(t16_rp[0]))
		t16_m_ok = t16_m_ok and t16_ms.size() == 1 and str((t16_ms[0] as Dictionary).get("func_op", "")) == str(t16_rp[1])
	var t16_vals := []
	for t16_p2 in t16_blk2.get("params", []):
		t16_vals.append(str((t16_p2 as Dictionary).get("value", "")))
	var t16_cmp2: Dictionary = FlowGraph.compile(t16_nodes2, "t16_eif")
	var t16_sc2: FlowScript = t16_cmp2.get("script")
	t16_m_ok = t16_m_ok and FlowGraph.eif_count(t16_blk2) == 2 and t16_vals == ["", "hp<50", "hp<80", "hp<100"] \
		and t16_sc2 != null and t16_sc2.to_dict() == t16_sc.to_dict() and FlowGraph.port_zh(t16_blk2, "eif2") == "否则如果2" \
		and FlowGraph.port_zh(t16_blk2, "else") == "否则" and str(FlowGraph.region_title(t16_blk2, "eif1")).begins_with("否则如果1") \
		and FlowGraph.is_eif_port("eif3") and not FlowGraph.is_eif_port("else")
	_chk(t16_m_ok, "FS16i 否则如果反编译展平：一个语句节点·4 语块顺序 则→否则如果1→否则如果2→否则·条件槽保留·再编译与原脚本相同")
	var t16_rs: Dictionary = FlowGraph.block_rects(t16_nodes2, t16_blk2)
	var t16_c: Dictionary = {}
	for t16_n3 in t16_nodes2:
		if str((t16_n3 as Dictionary).get("id", "")) == "c":
			t16_c = t16_n3
	var t16_c_pos: Vector2 = t16_c.get("pos", Vector2.ZERO)
	FlowGraph.set_eif_count(t16_nodes2, t16_blk2, 1)
	var t16_c_p0: Dictionary = FlowGraph._p0(t16_c)
	var t16_red_ok: bool = FlowGraph.eif_count(t16_blk2) == 1 and (t16_blk2.get("params", []) as Array).size() == 3 \
		and str(t16_c_p0.get("from", "")) == "" and (t16_c.get("pos", Vector2.ZERO)) == t16_c_pos \
		and FlowGraph.block_regions(t16_blk2) == [FlowGraph.PORT_BODY, "eif1", FlowScript.BODY_ELSE]
	FlowGraph.set_block_kind(t16_nodes2, t16_blk2, "while")
	var t16_b: Dictionary = {}
	for t16_n4 in t16_nodes2:
		if str((t16_n4 as Dictionary).get("id", "")) == "b":
			t16_b = t16_n4
	t16_red_ok = t16_red_ok and FlowGraph.eif_count(t16_blk2) == 0 and FlowGraph.block_regions(t16_blk2) == [FlowGraph.PORT_BODY] \
		and str(FlowGraph._p0(t16_b).get("from", "")) == ""
	var t16_blk3 := FlowGraph.make_block(Vector2.ZERO, "blk3", "if")
	FlowGraph.set_eif_count([], t16_blk3, 30)
	_chk(t16_red_ok and FlowGraph.eif_count(t16_blk3) == FlowGraph.EIF_MAX and (t16_blk3["params"] as Array).size() == 2 + FlowGraph.EIF_MAX \
		and ((t16_rs["eif1"] as Dictionary)["frame"] as Rect2).position.y >= ((t16_rs["body"] as Dictionary)["frame"] as Rect2).end.y - 0.001,
		"FS16j 减「否则如果」=成员留原处·接续断开；换语句种类=分支取消；上限 %d；语块框自上而下 则→否则如果" % FlowGraph.EIF_MAX)
	var t16_bad := FlowGraph.make_node("func", Vector2.ZERO, "x9")
	FlowGraph.set_op(t16_bad, "toast")
	((t16_bad["params"] as Array)[0] as Dictionary)["from"] = "blk1"
	((t16_bad["params"] as Array)[0] as Dictionary)["from_port"] = "eif3"
	var t16_nodes3: Array = [t16_trig, t16_blk, t16_bad]
	((t16_bad["params"] as Array)[1] as Dictionary)["value"] = "x"
	((t16_blk["params"] as Array)[0] as Dictionary)["from"] = "trig"
	var t16_cmp3: Dictionary = FlowGraph.compile(t16_nodes3, "t16_badport")
	var t16_port_bad := ""
	for t16_e3 in (t16_cmp3.get("errors", PackedStringArray()) as PackedStringArray):
		if str(t16_e3).contains("「否则如果3」口"):
			t16_port_bad = str(t16_e3)
			break
	_chk(t16_port_bad.contains("「否则如果3」口") and t16_port_bad.contains("没有这个语块"),
		"FS16k 接到不存在的「否则如果3」口=结构错点名（实测 %s）" % t16_port_bad)
	## FS16l 落盘往返：wizard/opt/eif 随图存读（m209 choices 落盘同类问题）
	var t16_dmg := FlowGraph.make_node("func", Vector2.ZERO, "dmg1")
	FlowGraph.set_op(t16_dmg, "cancel") ## 角色选择器槽=向导+可留空（opt）
	((t16_dmg["params"] as Array)[1] as Dictionary)["value"] = "closest"
	var t16_plain: Array = FlowScriptStore.nodes_to_plain([t16_trig, t16_blk, t16_q, t16_dmg, t16_tsel])
	var t16_back: Array = FlowScriptStore.nodes_from_plain(JSON.parse_string(JSON.stringify(t16_plain)))
	var t16_rt_ok := false
	for t16_nb in t16_back:
		var t16_nbd: Dictionary = t16_nb
		if str(t16_nbd.get("id", "")) == "blk1":
			t16_rt_ok = FlowGraph.eif_count(t16_nbd) == 2 and (t16_nbd.get("params", []) as Array).size() == 4
		if str(t16_nbd.get("id", "")) == "q1":
			t16_rt_ok = t16_rt_ok and str((((t16_nbd["params"] as Array)[0] as Dictionary)).get("wizard", "")) == "query"
		if str(t16_nbd.get("id", "")) == "dmg1":
			var t16_ps: Array = t16_nbd.get("params", [])
			var t16_w_found := false
			var t16_o_found := false
			for t16_pd in t16_ps:
				if str((t16_pd as Dictionary).get("wizard", "")) == "selector":
					t16_w_found = true
				if bool((t16_pd as Dictionary).get("opt", false)):
					t16_o_found = true
			t16_rt_ok = t16_rt_ok and t16_w_found and t16_o_found
		if str(t16_nbd.get("id", "")) == "s1":
			t16_rt_ok = t16_rt_ok and ((t16_nbd["params"] as Array)[2] as Dictionary).has("choices")
	_chk(t16_rt_ok, "FS16l 落盘往返：wizard/opt/eif/choices 随图存读不失真（保存再载入向导仍在）")
	## FS16m【m210·地毯式盘点】本该选取却靠打字的槽全部接了数据源向导
	var t16_wmap := {}
	var t16_dyn_n := 0
	var t16_dyn_bad := ""
	for t16_op4 in FlowSignature.SIGNATURES.keys():
		for t16_sp4 in FlowSignature.params_of(str(t16_op4)):
			var t16_ty := str((t16_sp4 as Dictionary).get("type", ""))
			var t16_wz := str((t16_sp4 as Dictionary).get("wizard", ""))
			t16_wmap["%s·%s" % [str(t16_op4), str((t16_sp4 as Dictionary).get("name", ""))]] = t16_wz
			if t16_ty == "event" or t16_ty == "danmaku_sel" or t16_ty == "clip":
				t16_dyn_n += 1
				if t16_wz != ("dyn:clips" if t16_ty == "clip" else "dyn:events"):
					t16_dyn_bad += "%s·%s " % [str(t16_op4), str((t16_sp4 as Dictionary).get("name", ""))]
	var t16_named_ok := str(t16_wmap.get("setspell·符卡名称", "")) == "dyn:spells" \
		and str(t16_wmap.get("cancel·操作方法名", "")) == "dyn:ops" and str(t16_wmap.get("letchara·角色操作", "")) == "dyn:ops" \
		and str(t16_wmap.get("letenemy·角色操作", "")) == "dyn:ops" and str(t16_wmap.get("ruleset·规则tag", "")) == "dyn:rule_tags" \
		and str(t16_wmap.get("for·遍历", "")) == "selector"
	var t16_fb_ok := false
	for t16_fp in PresetTriggers.params_of("l_feedback"):
		if str((t16_fp as Dictionary).get("name", "")) == "事件":
			t16_fb_ok = ((t16_fp as Dictionary).get("choices", []) as Array).size() == 12 ## 固定 12 项=列式选取（短目录用下拉）
	_chk(t16_dyn_n >= 16 and t16_dyn_bad == "" and t16_named_ok and t16_fb_ok,
		"FS16m 数据源向导：弹幕事件/弹幕选择/片段名 %d 处=dyn:events/clips；符卡名/操作名/规则 tag/循环遍历=向导；反馈触发器事件=12 项列式选取（异常：%s）" % [t16_dyn_n, t16_dyn_bad])
	## ===== FS17【m210·作者 20261226】rand() 弹幕表达式／historyc·historyt（章节数据·玩家历史记录）=====
	## FS17a rand() 改写（策划案 L281：从 [0,1) 的一个随机数——m211 作者换回 Godot 正常实现）；同族随机函数与无关写法不动
	var t17_tr_ok: bool = DanmakuExpr._translate("rand()") == "(randf())" \
	and DanmakuExpr._translate("1+2*rand()") == "1+2*(randf())" \
	and DanmakuExpr._translate(" rand ( ) ").strip_edges() == "(randf())" \
		and DanmakuExpr._translate("randf_range(1,2)") == "randf_range(1,2)" \
		and DanmakuExpr._translate("xrand()") == "xrand()" and DanmakuExpr._translate("randomp") == "randomp" \
		and DanmakuExpr._translate("log (2,8)") == "(log(8)/log(2))" and DanmakuExpr._translate("ave (1,2)") == "(1+2)/2" \
		and DanmakuExpr._translate("gettarget (x)") == "target_x" ## 策划案书写习惯=函数名与括号间留空格
	_chk(t17_tr_ok, "FS17a rand()→randf() 词边界改写；randf_range/无关标识符不动；函数名后留空格（rand ()/log (x,y)）照样改写")
	## FS17b 含随机数的表达式不做常量折叠：每次求值现取，落在 [0,1)
	var t17_ex := DanmakuExpr.new()
	var t17_c_ok: bool = t17_ex.compile("rand()", PackedStringArray()) and not t17_ex.is_constant()
	var t17_vals: Array = []
	for t17_i in 200:
		t17_vals.append(t17_ex.execute_dict({}))
	var t17_all_in: bool = true
	var t17_distinct := {}
	for t17_v in t17_vals:
		if float(t17_v) < 0.0 or float(t17_v) >= 1.0:
			t17_all_in = false
		t17_distinct[float(t17_v)] = true
	var t17_ex2 := DanmakuExpr.new()
	t17_ex2.compile("1+1", PackedStringArray())
	_chk(t17_c_ok and t17_all_in and t17_distinct.size() > 100 and t17_ex2.is_constant() and is_equal_approx(t17_ex2.const_value(), 2.0),
		"FS17b rand() 编译成立·非常量（200 次求值 %d 个不同值·全在 [0,1)）；真常量照常折叠" % t17_distinct.size())
	var t17_ex3 := DanmakuExpr.new()
	var t17_mix_ok: bool = t17_ex3.compile("rand()*10+t", PackedStringArray(["t"])) and not t17_ex3.is_constant() \
		and t17_ex3.eval_num({"t": 5.0}) >= 5.0 and t17_ex3.eval_num({"t": 5.0}) < 15.0
	_chk(t17_mix_ok, "FS17c rand() 与变量混用：求值随随机数变化")
	## FS17d 事件参数字段（speed 等）直接写 rand()：编译通过、非常量
	var t17_ev := DanmakuEventData.new()
	t17_ev.event_name = "t17_rand"
	t17_ev.speed = "rand()*100"
	var t17_errs: Array[String] = t17_ev.compile()
	var t17_sp: float = t17_ev.ex_speed.eval_num({}) if t17_ev.ex_speed != null else -1.0
	var t17_sp2: float = t17_ev.ex_speed.eval_num({}) if t17_ev.ex_speed != null else -1.0
	_chk(t17_errs.is_empty() and t17_ev.ex_speed != null and not t17_ev.ex_speed.is_constant() \
		and t17_sp > 0.0 and t17_sp <= 100.0 and t17_sp2 > 0.0 and t17_sp2 <= 100.0,
		"FS17d 事件参数 speed=rand()*100：编译通过（此前=解析失败取默认）·两次求值 %.3f / %.3f" % [t17_sp, t17_sp2])
	## FS17e 流程条件（eval_cond）里的 rand()
	var t17_true := 0
	var t17_false := 0
	for t17_j in 300:
		if FlowGraph.eval_cond("rand()<0.5", {}):
			t17_true += 1
		else:
			t17_false += 1
	_chk(t17_true > 60 and t17_false > 60, "FS17e 流程条件 rand()<0.5：300 次里 真 %d／假 %d（每次求值现取）" % [t17_true, t17_false])
	## FS17f 历史记录（内存口径）：此前=不含本次到访
	var t17_hp0: bool = LevelState.history_persist
	var t17_hpath0: String = LevelState.history_path
	LevelState.history_persist = false
	LevelState.history.clear()
	LevelState.history_visits_reset()
	var t17_v0: Dictionary = LevelState.history_view("c1")
	LevelState.history_visit_enter("c1")
	var t17_v1: Dictionary = LevelState.history_view("c1")
	LevelState.history_visit_leave("c1", true)
	var t17_v2: Dictionary = LevelState.history_view("c1")
	LevelState.history_visit_enter("c1")
	var t17_v3: Dictionary = LevelState.history_view("c1")
	LevelState.history_visit_leave("c1", false)
	var t17_v4: Dictionary = LevelState.history_view("c1")
	_chk(t17_v0 == {"historyc": 0.0, "historyt": 0.0} and t17_v1 == {"historyc": 0.0, "historyt": 0.0}
		and t17_v2 == {"historyc": 1.0, "historyt": 1.0} and t17_v3 == {"historyc": 1.0, "historyt": 1.0}
		and t17_v4 == {"historyc": 1.0, "historyt": 2.0} and LevelState.history_text("c1") == "1/2",
		"FS17f 历史记录口径：首次到访 0/0→通关后 1/1→再到访中 1/1→未通关离开 1/2（此前=不含本次）")
	## FS17g 落盘往返（路径重定向到探针沙箱——不碰玩家真实记录）
	var t17_hp_file := "res://Tests/_tmp/m210_history_probe.json"
	if FileAccess.file_exists(t17_hp_file):
		DirAccess.remove_absolute(t17_hp_file)
	LevelState.history_persist = true
	LevelState.history_path = t17_hp_file
	LevelState.history.clear()
	LevelState._history_loaded = false
	LevelState.history_visit_enter("cX")
	var t17_file_ok: bool = FileAccess.file_exists(t17_hp_file)
	LevelState.history.clear() ## 模拟重启
	LevelState._history_loaded = false
	LevelState.history_load()
	var t17_rl: Dictionary = LevelState.history_of("cX")
	_chk(t17_file_ok and int(t17_rl.get("t", -1)) == 1,
		"FS17g 历史记录落盘往返：进入后写盘·重读=进入 1 次（路径=探针沙箱）")
	LevelState.history_persist = false
	LevelState.history_path = t17_hpath0
	LevelState.history.clear()
	LevelState.history_visits_reset()
	LevelState._history_loaded = false
	if FileAccess.file_exists(t17_hp_file):
		DirAccess.remove_absolute(t17_hp_file)
	## FS17h ChapterFlow 接线：进入记账·结束记通关·条件语境与弹幕语境带 historyc/historyt
	var t17_flow := ChapterFlow.new()
	t17_flow.level_scripts_auto = false
	LevelState.history.clear()
	LevelState.history_visits_reset()
	var t17_rows: Array = [
		{"id": "c1", "name": "C1", "order": "1", "loop": "trigged", "transition": "next"},
		{"id": "c2", "name": "C2", "order": "2", "loop": "trigged"},
	]
	t17_flow.start_rows(t17_rows)
	var t17_cv1: Dictionary = LevelState.history_view("c1")
	var t17_mem1: Dictionary = t17_flow.run[0] if not t17_flow.run.is_empty() else {}
	var t17_vals1: Dictionary = t17_flow._cond_vals(t17_mem1)
	t17_flow.trigged()
	var t17_cv2: Dictionary = LevelState.history_view("c1")
	var t17_cv3: Dictionary = LevelState.history_view("c2")
	var t17_ctx: Dictionary = t17_flow.chapter_ctx()
	var t17_cv_ok: bool = t17_cv1 == {"historyc": 0.0, "historyt": 0.0} and t17_cv2 == {"historyc": 1.0, "historyt": 1.0} \
		and t17_cv3 == {"historyc": 0.0, "historyt": 0.0} \
		and float(t17_vals1.get("historyc", -1.0)) == 0.0 and float(t17_vals1.get("historyt", -1.0)) == 0.0 \
		and float(t17_ctx.get("historyc", -1.0)) == 0.0 and float(t17_ctx.get("historyt", -1.0)) == 0.0 \
		and int(LevelState.history_of("c1").get("c", 0)) == 1 and int(LevelState.history_of("c2").get("t", 0)) == 1
	_chk(t17_cv_ok, "FS17h ChapterFlow：进入 c1 记一笔（到访中读 0/0）→trigged 结束=通关 1/1→进入 c2；条件语境/弹幕语境带 historyc/historyt")
	## FS17i 阈值条件含随机数=每拍重新掷（引用输入不变也求值）；纯常量条件仍只在首次为真
	var t17_edge_rand := 0
	for t17_k in 300:
		if t17_flow._threshold_edge("t17r", "historyt>=0 and rand()<0.5", {}):
			t17_edge_rand += 1
	var t17_edge_const := 0
	for t17_k2 in 10:
		if t17_flow._threshold_edge("t17c", "historyt>=0", {}):
			t17_edge_const += 1
	_chk(t17_edge_rand > 10 and t17_edge_const == 1,
		"FS17i 阈值上升沿：含 rand() 的条件每拍重新掷（300 拍触发 %d 次）；不含随机数的常量条件只首拍 1 次（实测 %d）" % [t17_edge_rand, t17_edge_const])
	var t17_vars_ok: bool = "historyc" in t17_flow._cond_vars() and "historyt" in t17_flow._cond_vars() \
		and "historyc" in DanmakuEventData.EXPR_VARS and "historyt" in DanmakuEventData.EXPR_VARS \
		and FlowGraph.query_desc("historyc") != "" and FlowGraph.query_desc("historyt") != "" \
		and t17_flow.history_track == true
	_chk(t17_vars_ok, "FS17j 变量表：流程条件语境与弹幕 EXPR_VARS 都含 historyc/historyt；查询目录有说明；记账开关缺省开")
	t17_flow.free()
	LevelState.history.clear()
	LevelState.history_visits_reset()
	_chk(not LevelState.history_persist and LevelState.history_view("c1") == {"historyc": 0.0, "historyt": 0.0},
		"FS17k 收尾：历史记录状态复原（不落盘·空记录——探针不碰玩家真实记录）")
	## ===== FS18【m211·作者 20261228】clean=两个选择器／历史记录只在真实对局记账／阈值条件与随机数的说明入文档 =====
	var t18_sig: Array = FlowSignature.params_of("clean")
	var t18_s0: Dictionary = t18_sig[0] if t18_sig.size() > 0 else {}
	var t18_s1: Dictionary = t18_sig[1] if t18_sig.size() > 1 else {}
	_chk(t18_sig.size() == 2 and str(t18_s0.get("name", "")) == "角色选择器" and str(t18_s0.get("type", "")) == "entity" \
		and str(t18_s0.get("wizard", "")) == "selector" and bool(t18_s0.get("opt", false)) and str(t18_s0.get("dflt", "x")) == "" \
		and str(t18_s1.get("name", "")) == "弹幕选择器" and str(t18_s1.get("type", "")) == "danmaku_sel" \
		and str(t18_s1.get("wizard", "")) == "dyn:events" and bool(t18_s1.get("opt", false)),
		"FS18a clean 签名=两个选择器：角色选择器（entity·选择器向导·留空=敌对一方）＋弹幕选择器（danmaku_sel·数据源向导 events·留空=全部）——实得 %s" % str(t18_sig))
	var t18_fp: Array = FlowGraph.func_params("clean")
	var t18_txt := FlowSignature.text_of("clean", ["enemies", "radius(120)"])
	var t18_txt2 := FlowSignature.text_of("clean", ["", ""])
	_chk(t18_fp.size() == 3 and str((t18_fp[1] as Dictionary).get("dtype", "")) == "list" and str((t18_fp[2] as Dictionary).get("dtype", "")) == "list" \
		and str((t18_fp[2] as Dictionary).get("wizard", "")) == "dyn:events" and t18_txt == "clean(enemies,radius(120))" and t18_txt2 == "clean()",
		"FS18b 节点槽=接续＋两形参（都是列表口·弹幕选择器带数据源向导）；文本 clean(enemies,radius(120))·全留空=clean()（实得 %s／%s）" % [t18_txt, t18_txt2])
	var t18_old := FlowScript.make("t18_old", "statictick", {}, [{"op": "clean", "args": ["inspellrange"]}])
	var t18_old_back: Dictionary = FlowGraph.compile(FlowGraph.nodes_from_script(t18_old), "t18old")
	var t18_old_ops: Array = (t18_old_back.get("script") as FlowScript).ops if t18_old_back.get("script") is FlowScript else []
	var t18_old_ok := t18_old_ops.size() == 1 and str(t18_old_ops[0].get("op", "")) == "clean" \
		and (t18_old_ops[0].get("args", []) as Array).size() == 2 \
		and str((t18_old_ops[0]["args"] as Array)[0]) == "inspellrange" and str((t18_old_ops[0]["args"] as Array)[1]) == ""
	_chk(t18_old_ok,
		"FS18c 旧文本 clean(inspellrange) 读入节点图再编译：旧值留在角色选择器位、弹幕选择器空（宿主据此走旧写法路径）——实得 %s" % str(t18_old_ops))
	var t18_ha := LevelState.history_allowed("versus", false, "") and not LevelState.history_allowed("versus", true, "") \
		and not LevelState.history_allowed("preview", false, "") and not LevelState.history_allowed("editor", false, "") \
		and not LevelState.history_allowed("versus", false, "D:/x/demo.thxp") and not LevelState.history_allowed("versus", false, "D:/x/public.thxe") \
		and not LevelState.history_allowed("versus", false, "D:/x/anything")
	_chk(t18_ha,
		"FS18d history_allowed：决斗·非无头·本进程没直接打开过包=记；无头／预览／编辑器模式／opened_package 非空=不记（哪些打开算「包」由编辑器 _mark_package_opened 定——见编辑器探针 BE16）")
	var t18_zh := PresetTriggers.zh_of("g_threshold") + PresetTriggers.zh_of("l_threshold")
	var t18_doc := FlowSignature.doc_of("clean")
	var t18_fs_path := THXKit.kpath("res://addons/thx_gamekit/core/kit.gd").get_base_dir().path_join("../../../docs/FLOW-SYNTAX.md").simplify_path() ## 内核根下的 docs（kpath 只映射 addons/thx_gamekit/ 前缀）
	var t18_fs_txt := ""
	if FileAccess.file_exists(t18_fs_path):
		t18_fs_txt = FileAccess.get_file_as_string(t18_fs_path)
	var t18_e1 := t18_zh.contains("rand()") and t18_zh.contains("由假变真")
	var t18_e2 := str(t18_doc.get("zh", "")).contains("角色选择器") and str(t18_doc.get("zh", "")).contains("弹幕选择器") and str(t18_doc.get("src", "")) == "新二 L1353"
	var t18_e3 := t18_fs_txt.contains("随机数与阈值触发") and t18_fs_txt.contains("randf()")
	_chk(t18_e1 and t18_e2 and t18_e3,
		"FS18e 阈值条件＋随机数的上升沿说明进了预设文档（全局/关卡阈值）与 FLOW-SYNTAX.md；clean 说明=两个选择器（新二 L1353）（预设 %s·clean %s·文档 %s len=%d path=%s）" % [
		str(t18_e1), str(t18_e2), str(t18_e3), t18_fs_txt.length(), t18_fs_path])
	var t18_sa: bool = EntityOps.split_args("self,radius(60)") == ["self", "radius(60)"] \
		and EntityOps.split_args("player,bandx(-500,500)") == ["player", "bandx(-500,500)"] \
		and EntityOps.split_args("self，radius(60)") == ["self", "radius(60)"] \
		and EntityOps.split_args("a,\"x,y\",b") == ["a", "\"x,y\"", "b"] \
		and EntityOps.split_args("iterate(hp>10,1),") == ["iterate(hp>10,1)", ""]
	_chk(t18_sa, "FS18f EntityOps.split_args 文本形参拆分：括号/引号内逗号不拆·全角逗号顶层=分隔·尾逗号留空位")
	var t18_mig: Array = FlowGraph.func_params("clean", {"范围": "inspellrange"})
	var t18_mig2: Array = FlowGraph.func_params("clean", {"角色选择器": "player", "范围": "radius(60)", "弹幕选择器": "older(30)"})
	var t18_mig_ok := t18_mig.size() == 3 and str((t18_mig[1] as Dictionary).get("name", "")) == "角色选择器" \
		and str((t18_mig[1] as Dictionary).get("value", "")) == "inspellrange" and str((t18_mig[2] as Dictionary).get("value", "x")) == "" \
		and str((t18_mig2[1] as Dictionary).get("value", "")) == "player" and str((t18_mig2[2] as Dictionary).get("value", "")) == "older(30)"
	_chk(t18_mig_ok,
		"FS18g 旧节点「范围」槽的值在重建槽位时挪到角色选择器位（不静默变成两槽留空）；新名已有值时以新名为准（实得 %s／%s）" % [str(t18_mig), str(t18_mig2)])
	var t18_nd: Dictionary = FlowGraph.make_node("func", Vector2.ZERO, "t18n")
	FlowGraph.set_op(t18_nd, "clean")
	var t18_nd_args: Array = []
	if (t18_nd.get("params", []) as Array).size() == 3:
		var t18_ps: Array = t18_nd["params"]
		t18_nd_args = t18_ps.slice(1) ## 两槽缺省留空
	var t18_bl_sc := FlowScript.make("t18bl", "statictick", {}, [{"op": "clean", "args": ["", ""]}])
	var t18_blank: Dictionary = FlowGraph.compile(FlowGraph.nodes_from_script(t18_bl_sc), "t18bl")
	var t18_blank_ops: Array = (t18_blank.get("script") as FlowScript).ops if t18_blank.get("script") is FlowScript else []
	var t18_blank_args: Array = t18_blank_ops[0].get("args", []) if t18_blank_ops.size() == 1 else ["?"]
	var t18_blank_ok: bool = t18_blank_ops.size() == 1 and str(t18_blank_args[0]) == "" and t18_blank_args.size() <= 2 \
		and (t18_blank_args.size() < 2 or str(t18_blank_args[1]) == "")
	_chk(t18_nd_args.size() == 2 and str((t18_nd_args[0] as Dictionary).get("value", "x")) == "" and str((t18_nd_args[1] as Dictionary).get("value", "x")) == ""
		and t18_blank_ok and (t18_blank.get("errors", PackedStringArray()) as PackedStringArray).is_empty(),
		"FS18h 新建的 clean 节点两槽缺省留空、编译不报错且形参全空（宿主按「留空=敌对一方＋全部」消费）——实得 %s" % str(t18_blank_ops))
	_chk(t18_fs_txt.contains("clean＝两个选择器") and t18_fs_txt.contains("留空=敌对一方"),
		"FS18i FLOW-SYNTAX.md 有 clean 两个选择器一节（含留空口径与旧写法说明）")
	var t18_wz_ok := str((FlowSignature.params_of("setloot")[1] as Dictionary).get("wizard", "")) == "dyn:loot" \
		and str((FlowSignature.params_of("droploot")[1] as Dictionary).get("wizard", "")) == "dyn:loot" \
		and str((FlowSignature.params_of("display")[2] as Dictionary).get("wizard", "")) == "dyn:fonts" \
		and str((FlowSignature.params_of("effect")[0] as Dictionary).get("wizard", "")) == "dyn:images" \
		and str((FlowSignature.params_of("image")[0] as Dictionary).get("wizard", "")) == "dyn:images" \
		and str((FlowSignature.params_of("dialog")[0] as Dictionary).get("wizard", "")) == "dyn:thx_dialog" \
		and str((FlowGraph.func_params("display")[3] as Dictionary).get("wizard", "")) == "dyn:fonts" ## 槽元数据随签名透传
	_chk(t18_wz_ok, "FS18j 资源类槽接数据源向导：战利品表×2=dyn:loot·display 字体=dyn:fonts·effect/image 图像资源=dyn:images·dialog 对话文件=dyn:thx_dialog")
	var t18_sl: Dictionary = FlowSignature.params_of("setloot")[2]
	var t18_sr: Dictionary = FlowSignature.params_of("setresource")[1]
	_chk((t18_sl.get("choices", []) as Array) == ["pp", "spell"] and (t18_sl.get("choices", []) as Array) == (t18_sr.get("choices", []) as Array),
		"FS18k setloot 资源名称=与 setresource 同一份资源目录下拉（pp／spell）——实得 %s" % str(t18_sl.get("choices", "?")))
	## ================= 【m212·作者 20261231】FS19 =================
	## FS19a directc 进查询目录（带说明）与取参目录；clean 弹幕选择器说明提到 spellrange()
	var t19_dc := ""
	for t19_it in FlowGraph.QUERY_ITEMS:
		if str((t19_it as Array)[0]) == "directc":
			t19_dc = FlowGraph.query_desc("directc")
	var t19_uby := false
	for t19_u in FlowGraph.UBY_PARAMS:
		t19_uby = t19_uby or str((t19_u as Array)[0]) == "directc"
	_chk(t19_dc.contains("16") and t19_dc.contains("22.5") and t19_uby and str((FlowSignature.params_of("clean")[1] as Dictionary).get("hint", "")).contains("spellrange()"),
		"FS19a directc=查询目录项（说明含 16 份/22.5°）＋取参目录项；clean 弹幕选择器说明含 spellrange()")
	## FS19b 弹幕选择器解析：spellrange()/inspellrange=圆+spellrange 标记；可接函数链
	var t19_s1 := BulletOps.parse_dsel("spellrange()")
	var t19_s2 := BulletOps.parse_dsel("inspellrange")
	var t19_s3 := BulletOps.parse_dsel("spellrange().older(30)")
	var t19_s4 := BulletOps.parse_dsel("radius(80.5).older(30)") ## 【m212 实锤】带小数的半径——此前按 . 拆段被拆坏
	var t19_s5 := BulletOps.parse_dsel("onami.radius(120)")
	_chk(str(t19_s1.get("shape", "")) == "circle" and bool(t19_s1.get("spellrange", false)) and str(t19_s2.get("shape", "")) == "circle" \
		and bool(t19_s3.get("spellrange", false)) and is_equal_approx(float(t19_s3.get("t_min", 0.0)), 30.0) \
		and is_equal_approx(float(t19_s4.get("r", 0.0)), 80.5) and is_equal_approx(float(t19_s4.get("t_min", 0.0)), 30.0) \
		and is_equal_approx(float(t19_s5.get("r", 0.0)), 120.0),
		"FS19b parse_dsel：spellrange()/inspellrange=圆·带 spellrange 标记；函数链 older(30) 共存；带小数半径 radius(80.5) 与裸事件名打头的链照常解析（实得 r=%s）" % str(t19_s4.get("r", "?")))
	## FS19c 有明确最大值的参数带 range（setspell 序号 1~3）→ 槽元数据透传
	var t19_ss := FlowGraph.func_params("setspell")
	var t19_rg: Variant = (t19_ss[2] as Dictionary).get("range", [])
	_chk(t19_rg is Array and (t19_rg as Array) == [1, 3, 1] and str((t19_ss[2] as Dictionary).get("stype", "")) == "int",
		"FS19c setspell 序号=带拖动条（range [1,3,1]）；槽带 stype=int——实得 %s" % str(t19_rg))
	## FS19d【m213·作者 20270101 更正】内核不再有符卡缺省每拍流程：FlowScriptStore 无 SPELL_TICK_DEFAULT 常量与
	## builtin_spell_tick_default/spell_tick_default_script/spell_tick_default_nodes；符卡消弹＝数据侧脚本
	## spelltick→clean("", spellrange())，节点图往返编译一致
	var t19_o := FlowScriptStore.new()
	var t19_st: Script = (t19_o as Object).get_script()
	var t19_has_dflt: bool = t19_st.get_script_constant_map().has("SPELL_TICK_DEFAULT")
	for t19_m in t19_st.get_script_method_list():
		if str((t19_m as Dictionary).get("name", "")) in ["builtin_spell_tick_default", "spell_tick_default_script", "spell_tick_default_nodes"]:
			t19_has_dflt = true
	var t19_sc := FlowScript.make("t19_mount", "spelltick", {}, [{"op": "clean", "args": ["", "spellrange()"]}])
	var t19_ops: Array = t19_sc.ops
	var t19_nd := FlowGraph.nodes_from_script(t19_sc)
	var t19_rc := FlowGraph.compile(t19_nd, "t19_mount")
	var t19_rs: FlowScript = t19_rc.get("script")
	_chk(not t19_has_dflt and t19_sc.trigger_fire() == "spelltick" and t19_ops.size() == 1 and str((t19_ops[0] as Dictionary).get("op", "")) == "clean" \
		and ((t19_ops[0] as Dictionary).get("args", []) as Array) == ["", "spellrange()"] \
		and t19_rs != null and t19_rs.trigger_fire() == "spelltick" and t19_rs.ops.size() == 1 \
		and str(((t19_rs.ops[0] as Dictionary).get("args", []) as Array)[1]) == "spellrange()" and (t19_rc.get("errors", PackedStringArray()) as PackedStringArray).is_empty(),
		"FS19d 内核无缺省每拍流程（常量/三函数已撤）；数据侧脚本 spelltick(){clean(\"\", spellrange())} 节点图往返编译一致·零结构错——实得 %s" % str(t19_rc.get("errors", [])))
	## ================= 【m213·作者 20270101】FS20 滑块（有特定上下限的字段=滑块可调；公式/留空=锁定） =================
	## FS20a 锁定判据：纯数字才解锁；公式/留空=锁定
	var t20_su: Array = [FlowSignature.slider_unlocked(""), FlowSignature.slider_unlocked("  "), FlowSignature.slider_unlocked("0.5"), FlowSignature.slider_unlocked(" 3 "),
		FlowSignature.slider_unlocked("-1.25"), FlowSignature.slider_unlocked("1e-3"), FlowSignature.slider_unlocked("pi/2"), FlowSignature.slider_unlocked("rate*2"),
		FlowSignature.slider_unlocked("0.5+0.25"), FlowSignature.slider_unlocked("sin(t)")]
	_chk(t20_su == [false, false, true, true, true, true, false, false, false, false],
		"FS20a 滑块锁定判据：纯数字（含负数/科学记数/两端空白）解锁，公式与留空锁定——实得 %s" % str(t20_su))
	## FS20b 写回文本：整数步长=整数；小数步长按步长小数位去尾零；π 上限写成 3.142
	var t20_st: Array = [FlowSignature.slider_text(2.0, [1, 3, 1]), FlowSignature.slider_text(0.5, [0.0, 1.0, 0.01]), FlowSignature.slider_text(1.0, [0.0, 1.0, 0.01]),
		FlowSignature.slider_text(1.575, [0.0, PI, 0.005]), FlowSignature.slider_text(PI, [0.0, PI, 0.005]), FlowSignature.slider_text(-0.25, [-PI, PI, 0.005]),
		FlowSignature.slider_text(80.0, [0.0, 256.0, 1.0]), FlowSignature.slider_text(0.1, [0.0, 1.0, 0.1])]
	_chk(t20_st == ["2", "0.5", "1", "1.575", "3.142", "-0.25", "80", "0.1"],
		"FS20b 滑块写回文本：整数步长=整数·两位/三位小数去尾零——实得 %s" % str(t20_st))
	## FS19e 素材库文件夹显示设置（纯函数）：最近祖先优先；未设=显示；按种类分开；过滤；目录树
	var t19_cfg := {"images": {"": true, "a": false, "a/b/c": true}}
	var t19_e := ContentFS.asset_dir_effective(t19_cfg, "images", "a") == false \
		and ContentFS.asset_dir_effective(t19_cfg, "images", "a/b") == false \
		and ContentFS.asset_dir_effective(t19_cfg, "images", "a/b/c/d") == true \
		and ContentFS.asset_dir_effective(t19_cfg, "images", "x/y") == true \
		and ContentFS.asset_dir_effective(t19_cfg, "fonts", "a") == true
	var t19_fl := ContentFS.asset_dirs_filter(t19_cfg, "images", PackedStringArray(["root.png", "a/1.png", "a/b/2.png", "a/b/c/3.png", "x/y/4.png"]))
	var t19_tr := ContentFS.asset_dirs_tree(PackedStringArray(["root.png", "a/1.png", "a/b/c/3.png", "a/b/c/d/4.png"]))
	_chk(t19_e and t19_fl == PackedStringArray(["root.png", "a/b/c/3.png", "x/y/4.png"]) \
		and (t19_tr as Dictionary).has("") and int(((t19_tr as Dictionary)["a"] as Dictionary)["n"]) == 1 \
		and ((t19_tr as Dictionary)[""] as Dictionary)["kids"] == ["a"] \
		and ((t19_tr as Dictionary)["a/b"] as Dictionary)["kids"] == ["a/b/c"],
		"FS19e 素材库文件夹显示：最近祖先设置优先·未设=显示·按种类分开；过滤与目录树——实得 %s" % str(t19_fl))
	## FS19f olds/ 隔离区在内容根扫描跳过表里
	_chk(ContentFS.RESOURCE_SKIP_DIRS.has("olds"), "FS19f olds/=隔离区在 RESOURCE_SKIP_DIRS 里")
	print("FLOWSCRIPT_DONE fails=%d" % _fails.size())
	get_tree().quit(1 if _fails.size() > 0 else 0)
