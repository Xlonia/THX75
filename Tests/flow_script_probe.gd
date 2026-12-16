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
	_chk(t10_o_total == 44 and t10_o_seen.size() == 44 and t10_lv_non_blk.size() == 44,
		"FS10d 角色/章节/关卡三范围的操作分组（不含代码块）=44 个且不重复（实测 %d/%d/%d）" % [t10_lv_non_blk.size(), t10_o_total, t10_o_seen.size()])
	_chk(t10_blk_scopes.size() == 3 and t10_blk_scopes == (["chara", "chapter", "level"] as Array),
		"FS10d2 代码块分组（if/for）出现在全部三个范围的操作菜单里（实测 %s）" % str(t10_blk_scopes))
	var t10_sp_ops: Array = FlowSignature.op_names("spell")
	_chk(t10_sp_ops.size() == 24 and str(t10_sp_ops[0]) == "svgresign" and t10_sp_ops.has("clean") and t10_sp_ops.has("toast"),
		"FS10e 符卡范围=角色级 24 个（符卡的操作排前）")
	var t10_f_has_lv := false
	var t10_f_cnt := 0
	for t10_fo0 in FlowSignature.op_names("field"):
		t10_f_cnt += 1
		if OpLevels.level_of(str(t10_fo0)) == PresetTriggers.LV_LEVEL:
			t10_f_has_lv = true
	_chk(not t10_f_has_lv and t10_f_cnt == 29, "FS10f 场地范围=章节 5+角色 24，不含关卡操作（批复 4）")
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
	## ========== FS11【流程 F3】代码块（if/for 顶部开口）+ 关卡操作形参登记 ==========
	_chk(FlowSignature.has_signature("graze") and FlowSignature.params_of("graze").size() == 1
		and FlowSignature.params_of("miss").is_empty() and FlowSignature.params_of("dialog").size() == 2
		and FlowSignature.params_of("settempo").size() == 4,
		"FS11a 关卡操作按策划案形参登记（graze 1／miss 0／dialog 2／settempo 4）")
	var t11_nosig: Array = []
	for t11_op0 in FlowSignature.op_names("level"):
		if not FlowSignature.has_signature(str(t11_op0)):
			t11_nosig.append(str(t11_op0))
	_chk(t11_nosig.is_empty() and FlowSignature.op_names("level").size() == 15, "FS11b 关卡操作 15 个全部有形参表（缺：%s）" % str(t11_nosig))
	_chk(FlowSignature.dtype_of(FlowSignature.params_of("if")[0]) == "prop" and str(FlowSignature.params_of("if")[0].get("name", "")) == "条件"
		and str(FlowSignature.params_of("for")[0].get("name", "")) == "遍历",
		"FS11c 代码块形参：if=条件（命题·三角）／for=遍历")
	_chk(OpLevels.is_registered("if") and OpLevels.is_registered("for") and OpLevels.level_of("if") == PresetTriggers.LV_CHARA
		and OpLevels.level_of("for") == PresetTriggers.LV_CHARA and not FlowSignature.doc_of("if").is_empty()
		and str(FlowSignature.doc_of("if").get("src", "")).contains("顶部开口"),
		"FS11d 代码块登记等级（角色级）与说明（出处=作者批复顶部开口）")
	var t11_blk := FlowScript.make_block("if", ["hp<50"], [{"op": "toast", "args": ["低血量"]},
		FlowScript.make_block("for", ["enemies()"], [{"op": "damage", "args": ["", "1"]}])],
		[{"op": "print", "args": ["满血"]}])
	var t11_sc := FlowScript.make("t11", "movetick", {}, [t11_blk, {"op": "bomb", "args": ["1"]}])
	var t11_back := FlowScript.from_dict(JSON.parse_string(JSON.stringify(t11_sc.to_dict())))
	_chk(t11_back.to_dict() == t11_sc.to_dict() and t11_sc.op_count() == 6 and t11_back.op_count() == 6,
		"FS11e 代码块 to_dict→JSON→from_dict 往返不变（节点数 6：if+toast+for+damage+print+bomb）")
	_chk(t11_sc.op_text(0) == "if(hp<50){toast(低血量);for(enemies()){damage(,1)}}else{print(满血)}"
		and t11_sc.op_text(1) == "bomb(1)" and t11_sc.op_step(0).is_empty(),
		"FS11f 代码块伪文本（编译预览用）与步骤形态（代码块=空）——实测 %s" % t11_sc.op_text(0))
	var t11_lv := FlowScript.make("t11lv", "", {}, [FlowScript.make_block("for", ["3"], [
		{"op": "dialog", "args": ["d", "t"]}, FlowScript.make_block("if", ["1"], [], [{"op": "bonus", "args": ["100"]}])])])
	var t11_v := t11_lv.level_violations("field")
	_chk(t11_lv.op_level_max() == PresetTriggers.LV_LEVEL and t11_lv.allowed_mounts() == (["chapter", "level"] as Array)
		and t11_lv.level_violations("chara").size() == 2 and t11_v.size() == 2
		and str(t11_v[0]).contains("代码块 1「循环」内 操作节点 1「dialog」（关卡级）")
		and str(t11_v[1]).contains("代码块 1「循环」内 代码块 2「如果」否则 操作节点 1「bonus」（关卡级）"),
		"FS11g 等级递归：块内最高操作=块等级；越界点名带块路径（实测 %s）" % "｜".join(t11_v))
	var t11_bad := FlowScript.make("t11bad", "", {}, [FlowScript.make_block("if", [""], [], []),
		FlowScript.make_block("for", ["2"], [{"op": "toast", "args": [""]}] )])
	var t11_be := t11_bad.errors()
	var t11_bw := t11_bad.warnings()
	_chk(t11_be.size() == 1 and str(t11_be[0]) == "代码块 2「循环」内 操作节点 1「toast」的参数「文本」未填",
		"FS11h 代码块检查（红）：块内操作形参未填；头部位留空不算错（执行口径：留空=恒成立/enemies()）——实测 %s" % "｜".join(t11_be))
	_chk(t11_bw.size() == 3 and str(t11_bw[1]) == "代码块 1「如果」内没有操作节点——把操作节点拖进它的顶部开口"
		and str(t11_bw[2]) == "代码块 1「如果」的「条件」留空=恒成立（「否则」内的操作节点不会执行）",
		"FS11i 代码块检查（琥珀）：块内为空／条件留空=恒成立——实测 %s" % "｜".join(t11_bw))
	var t11_bw2: PackedStringArray = FlowScript.make("t11w2", "", {}, [FlowScript.make_block("for", [""], [{"op": "print", "args": ["x"]}])]).warnings()
	_chk(t11_bw2.size() == 2 and str(t11_bw2[1]) == "代码块 1「循环」的「遍历」留空=按 enemies() 对每个敌方角色执行一次",
		"FS11i2 循环块「遍历」留空=琥珀提醒（按 enemies()）——实测 %s" % "｜".join(t11_bw2))
	## —— 节点图：代码块编译／块成员链接／拖放判定／自动排版／往返 ——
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
	(t11_b2["params"][1] as Dictionary)["value"] = "enemies()"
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
	## 链接：触发器→块1（块后）→bomb；块1「则」=toast→块2（循环体=damage）；块1「否则」=print
	(t11_b1["params"][0] as Dictionary)["from"] = "trig"
	(t11_f2["params"][0] as Dictionary)["from"] = "b1"
	_chk(FlowGraph.block_insert(t11_nodes, t11_b1, t11_f1, FlowGraph.PORT_BODY, 0) == 0
		and FlowGraph.block_insert(t11_nodes, t11_b1, t11_b2, FlowGraph.PORT_BODY, 1) == 1
		and FlowGraph.block_insert(t11_nodes, t11_b2, t11_f3, FlowGraph.PORT_BODY, 0) == 0
		and FlowGraph.block_insert(t11_nodes, t11_b1, t11_f4, FlowGraph.PORT_ELSE, 0) == 0,
		"FS11j 块成员收入 block_insert（先抽原位再接进链）")
	var t11_ids := func(arr: Array) -> PackedStringArray:
		var o := PackedStringArray()
		for x in arr:
			o.append(str((x as Dictionary).get("id", "")))
		return o
	_chk(t11_ids.call(FlowGraph.block_members(t11_nodes, "b1", FlowGraph.PORT_BODY)) == PackedStringArray(["f1", "b2"])
		and t11_ids.call(FlowGraph.block_members(t11_nodes, "b1", FlowGraph.PORT_ELSE)) == PackedStringArray(["f4"])
		and t11_ids.call(FlowGraph.block_members(t11_nodes, "b2", FlowGraph.PORT_BODY)) == PackedStringArray(["f3"]),
		"FS11k 块成员链（块体首节点接续自带块出口标记）")
	var t11_m3: Dictionary = FlowGraph.membership(t11_nodes, t11_f3)
	_chk(str((t11_m3.get("blk", {}) as Dictionary).get("id", "")) == "b2" and str(t11_m3.get("port", "")) == FlowGraph.PORT_BODY
		and int(t11_m3.get("index", -1)) == 0 and FlowGraph.membership(t11_nodes, t11_f2).is_empty()
		and str(FlowGraph.membership(t11_nodes, t11_f4).get("port", "")) == FlowGraph.PORT_ELSE,
		"FS11l 块归属 membership（块内任意深度／块后节点=不在块内）")
	var t11_cmp: Dictionary = FlowGraph.compile(t11_nodes, "t11g")
	var t11_gs: FlowScript = t11_cmp.get("script")
	_chk((t11_cmp.get("errors", PackedStringArray()) as PackedStringArray).is_empty() and t11_gs != null
		and t11_gs.to_dict() == FlowScript.make("t11g", "movetick", {}, [t11_blk, {"op": "bomb", "args": ["1"]}]).to_dict(),
		"FS11m 节点图→脚本：代码块递归编译（if{toast;for{damage}}else{print}→bomb）——错：%s" % "｜".join(PackedStringArray(t11_cmp.get("errors", []))))
	_chk(int(t11_f1.get("_chain_i", 0)) == 1 and str(t11_f1.get("_path", "")) == "代码块 1「如果」内 "
		and FlowGraph.label(t11_f3) == "代码块 1「如果」内 代码块 2「循环」内 操作节点 1「damage」"
		and FlowGraph.label(t11_f4) == "代码块 1「如果」否则 操作节点 1「print」"
		and FlowGraph.label(t11_f2) == "操作节点 2「bomb」" and FlowGraph.label(t11_b2) == "代码块 1「如果」内 代码块 2「循环」",
		"FS11n 编译后的节点名带块路径（与 FlowScript 检查消息同一拼法——编辑器按它把红字落到节点）")
	var t11_re: Dictionary = FlowGraph.compile(FlowGraph.nodes_from_script(t11_gs), "t11g")
	_chk((t11_re.get("script") as FlowScript).to_dict() == t11_gs.to_dict()
		and (t11_re.get("errors", PackedStringArray()) as PackedStringArray).is_empty(),
		"FS11o 反编译自动排版：脚本→节点图→脚本 往返不变")
	var t11_dig := FlowGraph.semantic_digest(t11_nodes)
	_chk(FlowGraph.semantic_digest(FlowScriptStore.nodes_from_plain(FlowScriptStore.nodes_to_plain(t11_nodes))) == t11_dig,
		"FS11p 存盘形态往返保留块类型与块出口标记（blk_kind/from_port）")
	FlowGraph.extract_node(t11_nodes, t11_f1)
	_chk(str((t11_b2["params"][0] as Dictionary).get("from", "")) == "b1"
		and str((t11_b2["params"][0] as Dictionary).get("from_port", "")) == FlowGraph.PORT_BODY
		and str((t11_f1["params"][0] as Dictionary).get("from", "")) == "",
		"FS11q 抽出块体链首 block_extract：下游自动接上块出口（链不断）")
	FlowGraph.block_insert(t11_nodes, t11_b1, t11_f1, FlowGraph.PORT_BODY, 0)
	_chk(FlowGraph.semantic_digest(t11_nodes) == t11_dig, "FS11r 抽出后再插回原位=语义不变")
	var t11_f5 := FlowGraph.make_node("func", Vector2(700, 600), "f5")
	FlowGraph.set_op(t11_f5, "toast")
	(t11_f5["params"][1] as Dictionary)["value"] = "x"
	t11_nodes.append(t11_f5)
	FlowGraph.block_insert(t11_nodes, t11_b1, t11_f5, FlowGraph.PORT_BODY, 99)
	_chk(t11_ids.call(FlowGraph.block_members(t11_nodes, "b1", FlowGraph.PORT_BODY)) == PackedStringArray(["f1", "b2", "f5"]),
		"FS11s 追加到块体链尾（越界下标钳制）")
	t11_f5["pos"] = Vector2(700, 50)
	FlowGraph.block_reorder(t11_nodes, t11_b1, FlowGraph.PORT_BODY)
	var t11_ro: bool = t11_ids.call(FlowGraph.block_members(t11_nodes, "b1", FlowGraph.PORT_BODY)) == PackedStringArray(["f5", "f1", "b2"])
	t11_f5["pos"] = Vector2(700, 600)
	FlowGraph.block_reorder(t11_nodes, t11_b1, FlowGraph.PORT_BODY)
	_chk(t11_ro and t11_ids.call(FlowGraph.block_members(t11_nodes, "b1", FlowGraph.PORT_BODY)) == PackedStringArray(["f1", "b2", "f5"]),
		"FS11t 块内按纵坐标换序 block_reorder")
	FlowGraph.block_layout(t11_nodes, t11_b1)
	var t11_rs: Dictionary = FlowGraph.block_rects(t11_nodes, t11_b1)
	var t11_frame: Rect2 = t11_rs["frame"]
	var t11_inside := (t11_f1["pos"] as Vector2).is_equal_approx((t11_b1["pos"] as Vector2) + Vector2(23.0, 90.0))
	for t11_p0 in [FlowGraph.PORT_BODY, FlowGraph.PORT_ELSE]:
		for t11_m0 in FlowGraph.block_members(t11_nodes, "b1", t11_p0):
			var t11_mr := Rect2(t11_m0["pos"], Vector2(FlowGraph.node_w(t11_m0, t11_nodes), FlowGraph.node_h(t11_m0, t11_nodes)))
			if not t11_frame.encloses(t11_mr):
				t11_inside = false
	_chk(t11_inside and FlowGraph.block_rects(t11_nodes, t11_b1)["else"] != Rect2() and FlowGraph.block_rects(t11_nodes, t11_b2)["else"] == Rect2(),
		"FS11u 自动排版 block_layout：成员进嵌套框（外 14 内 9）、全部落在块框内；只有 if 块有「否则」区域")
	var t11_dt1: Dictionary = FlowGraph.block_drop_target(t11_nodes, (t11_f1["pos"] as Vector2) + Vector2(10, 4), "zz")
	var t11_dt2: Dictionary = FlowGraph.block_drop_target(t11_nodes, (t11_f4["pos"] as Vector2) + Vector2(10, 4), "zz")
	var t11_dt3: Dictionary = FlowGraph.block_drop_target(t11_nodes, (t11_f3["pos"] as Vector2) + Vector2(10, 4), "zz")
	_chk(str((t11_dt1.get("blk", {}) as Dictionary).get("id", "")) == "b1" and str(t11_dt1.get("port", "")) == FlowGraph.PORT_BODY
		and str((t11_dt2.get("blk", {}) as Dictionary).get("id", "")) == "b1"
		and str(t11_dt2.get("port", "")) == FlowGraph.PORT_ELSE
		and str((t11_dt3.get("blk", {}) as Dictionary).get("id", "")) == "b2" and str(t11_dt3.get("port", "")) == FlowGraph.PORT_BODY
		and FlowGraph.block_drop_target(t11_nodes, Vector2(5000, 5000), "zz").is_empty(),
		"FS11v 拖放落点：块体=则／否则区域、嵌套取最内层、块外=空")
	## 【m205】落点细则：成员上半=插它前面、下半=插它后面；顶部开口=体首；不计被拖节点；
	## 祖先块=合法落点（块内换区域）；自己的后代块不当目标
	var t11_h1 := FlowGraph.node_h(t11_f1, t11_nodes)
	var t11_dt1b: Dictionary = FlowGraph.block_drop_target(t11_nodes, (t11_f1["pos"] as Vector2) + Vector2(10, t11_h1 - 4.0), "zz")
	var t11_open: Dictionary = FlowGraph.block_drop_target(t11_nodes, (t11_b1["pos"] as Vector2) + Vector2(FlowGraph.node_w(t11_b1, t11_nodes) / 2.0, 0.0), "zz")
	var t11_h5 := FlowGraph.node_h(t11_f5, t11_nodes)
	var t11_self: Dictionary = FlowGraph.block_drop_target(t11_nodes, (t11_f5["pos"] as Vector2) + Vector2(10, t11_h5 - 4.0), "f5")
	var t11_self2: Dictionary = FlowGraph.block_drop_target(t11_nodes, (t11_f5["pos"] as Vector2) + Vector2(10, 4.0), "f5")
	var t11_anc: Dictionary = FlowGraph.block_drop_target(t11_nodes, (t11_f4["pos"] as Vector2) + Vector2(10, 4.0), "b2")
	var t11_desc: Dictionary = FlowGraph.block_drop_target(t11_nodes, (t11_f3["pos"] as Vector2) + Vector2(10, 4.0), "b1")
	_chk(int(t11_dt1.get("index", -1)) == 0 and int(t11_dt1b.get("index", -1)) == 1
		and str((t11_open.get("blk", {}) as Dictionary).get("id", "")) == "b1" and str(t11_open.get("port", "")) == FlowGraph.PORT_BODY
		and int(t11_open.get("index", -1)) == 0
		and str((t11_self.get("blk", {}) as Dictionary).get("id", "")) == "b1" and int(t11_self.get("index", -1)) == 2
		and int(t11_self2.get("index", -1)) == 2
		and str((t11_anc.get("blk", {}) as Dictionary).get("id", "")) == "b1" and str(t11_anc.get("port", "")) == FlowGraph.PORT_ELSE
		and t11_desc.is_empty(),
		"FS11v2 落点细则：上半/下半定位·顶部开口=体首·不计被拖节点·祖先块合法·后代块不当目标（实测 %s｜%s｜%s｜%s｜%s｜%s）" % [
			str(t11_dt1.get("index", -9)), str(t11_dt1b.get("index", -9)), str(t11_open), str(t11_self.get("index", -9)), str(t11_self2.get("index", -9)), str(t11_anc.get("port", "?"))])
	_chk(FlowGraph.block_insert(t11_nodes, t11_b2, t11_b1, FlowGraph.PORT_BODY) == -1
		and FlowGraph.block_insert(t11_nodes, t11_b1, t11_b1, FlowGraph.PORT_BODY) == -1,
		"FS11w 不能把块收进自己的后代块／自己")
	var t11_f3_pos: Vector2 = t11_f3["pos"]
	FlowGraph.block_shift(t11_nodes, t11_b1, Vector2(10, 5))
	var t11_sh := ((t11_f3["pos"] as Vector2) - t11_f3_pos).is_equal_approx(Vector2(10, 5))
	FlowGraph.block_shift(t11_nodes, t11_b1, Vector2(-10, -5))
	_chk(t11_sh, "FS11x 整块平移 block_shift：成员（含嵌套块内）随动")
	_chk(FlowGraph.node_w(t11_b2, t11_nodes) == FlowGraph.BLK_W and FlowGraph.node_w(t11_b1, t11_nodes) == FlowGraph.BLK_W + 46.0
		and FlowGraph.node_w(t11_b1) == FlowGraph.BLK_W and FlowGraph.node_w(t11_f1) == FlowGraph.NODE_W,
		"FS11y 块宽随嵌套递增（内含块的块=309+46；无节点表=缺省 309）")
	## —— 结构错（每个用例一张独立小图：触发器→块→操作）——
	var t11_err := func(setup: Callable) -> String:
		var ns: Array = []
		var tr := FlowGraph.make_node("trig", Vector2.ZERO, "tr")
		FlowGraph.set_preset(tr, "movetick")
		ns.append(tr)
		var bk := FlowGraph.make_block(Vector2(340, 0), "bk", "if")
		(bk["params"][1] as Dictionary)["value"] = "1"
		(bk["params"][0] as Dictionary)["from"] = "tr"
		ns.append(bk)
		var f := FlowGraph.make_node("func", Vector2(700, 0), "f")
		FlowGraph.set_op(f, "toast")
		(f["params"][1] as Dictionary)["value"] = "x"
		ns.append(f)
		setup.call(ns, tr, bk, f)
		return "｜".join(PackedStringArray(FlowGraph.compile(ns, "x").get("errors", [])))
	var t11_e1: String = t11_err.call(func(ns: Array, tr: Dictionary, _bk: Dictionary, f: Dictionary):
		(f["params"][0] as Dictionary)["from"] = "tr"
		(f["params"][0] as Dictionary)["from_port"] = FlowGraph.PORT_BODY)
	var t11_e2: String = t11_err.call(func(ns: Array, _tr: Dictionary, bk: Dictionary, f: Dictionary):
		FlowGraph.set_block_kind(ns, bk, "for")
		(f["params"][0] as Dictionary)["from"] = "bk"
		(f["params"][0] as Dictionary)["from_port"] = FlowGraph.PORT_ELSE)
	var t11_e3: String = t11_err.call(func(ns: Array, _tr: Dictionary, bk: Dictionary, f: Dictionary):
		(f["params"][0] as Dictionary)["from"] = "bk"
		(f["params"][0] as Dictionary)["from_port"] = FlowGraph.PORT_ELSE
		var g9 := FlowGraph.make_node("func", Vector2(700, 200), "g9")
		FlowGraph.set_op(g9, "print")
		(g9["params"][1] as Dictionary)["value"] = "y"
		(g9["params"][0] as Dictionary)["from"] = "bk"
		(g9["params"][0] as Dictionary)["from_port"] = FlowGraph.PORT_ELSE
		ns.append(g9))
	var t11_e4: String = t11_err.call(func(ns: Array, _tr: Dictionary, _bk: Dictionary, _f: Dictionary):
		ns.append(FlowGraph.make_block(Vector2(900, 700), "b9", "for")))
	var t11_e5: String = t11_err.call(func(_ns: Array, _tr: Dictionary, bk: Dictionary, f: Dictionary):
		(f["params"][0] as Dictionary)["from"] = "bk"
		(f["params"][0] as Dictionary)["from_port"] = FlowGraph.PORT_BODY)
	_chk(t11_e1.contains("上游不是代码块") and t11_e2.contains("循环块没有这个口")
		and t11_e3.contains("代码块「如果」的「否则」口的接续有 2 个下游") and t11_e3.contains("接续只能一对一")
		and t11_e4.contains("代码块「循环」未接入接续链") and t11_e4.contains("或拖进代码块的顶部开口")
		and t11_e5 == "",
		"FS11z 结构错：块出口接到非块／for 无「否则」口／块出口分叉／代码块未入链／合规图零错——实测 %s ｜ %s ｜ %s ｜ %s ｜ %s" % [t11_e1, t11_e2, t11_e3, t11_e4, t11_e5])
	_chk(FlowGraph.block_insert(t11_nodes, t11_b1, t11_f5, FlowGraph.PORT_BODY, 2) == 2
		and t11_ids.call(FlowGraph.block_members(t11_nodes, "b1", FlowGraph.PORT_BODY)) == PackedStringArray(["f1", "b2", "f5"])
		and (FlowGraph.compile(t11_nodes, "x").get("errors", PackedStringArray()) as PackedStringArray).is_empty(),
		"FS11aa 块体链复位后编译零错")
	FlowGraph.set_block_kind(t11_nodes, t11_b1, "for")
	_chk(FlowGraph.block_regions(t11_b1) == ([FlowGraph.PORT_BODY] as Array) and str((t11_f4["params"][0] as Dictionary).get("from", "")) == ""
		and str(t11_b1.get("title", "")) == "循环（for）" and str((t11_b1["params"][1] as Dictionary).get("name", "")) == "遍历"
		and str((t11_b1["params"][0] as Dictionary).get("from", "")) == "trig",
		"FS11ab 换块类型 if→for：「否则」链松开、块前接续保留、头部位=遍历")
	print("FLOWSCRIPT_DONE fails=%d" % _fails.size())
	get_tree().quit(1 if _fails.size() > 0 else 0)
