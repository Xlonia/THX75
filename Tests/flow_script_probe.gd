extends Node
## =============================================================
## flow_script_probe —— 流程系统 F0（作者修正口径 20261213）断言探针（无头）
## 覆盖：预设触发器表 PresetTriggers／操作等级表 OpLevels／脚本数据形态与等级规则
## FlowScript／节点图存读对称 node_graph.serialize/deserialize。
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
	## —— FS1 预设表完整性（策划案里的触发器=系统提供的预设）——
	var names: Array = PresetTriggers.names()
	_chk(names.size() == 27, "FS1 预设触发器共 27 个（角色 13+符卡 6+章节 8；实测 %d）" % names.size())
	var bad := PackedStringArray()
	for nm in names:
		var p: Dictionary = PresetTriggers.get_preset(str(nm))
		for key in ["level", "zh", "params", "src"]:
			if not p.has(key):
				bad.append("%s.%s" % [str(nm), key])
		for spec in PresetTriggers.params_of(str(nm)):
			for key in ["name", "type", "hint", "dflt"]:
				if not (spec as Dictionary).has(key):
					bad.append("%s.形参.%s" % [str(nm), key])
	_chk(bad.is_empty(), "FS1 每个预设有 level/zh/params/src，形参四字段齐全（异常：%s）" % ("/".join(bad) if not bad.is_empty() else "无"))
	## —— FS2 预设形参（触发器节点的参数决定检测什么）——
	_pnames("threshold", ["条件"])
	_pnames("feedback", ["事件"])
	_pnames("dmapproach", ["距离数字", "弹幕选择器"])
	_pnames("dmif", ["条件", "弹幕选择器"])
	_pnames("smif", ["条件", "弹幕选择器"])
	_pnames("deathrattle", ["弹幕事件选择器"])
	_pnames("spellstartc", ["序号"])
	_pnames("spelltickc", ["序号"])
	_pnames("spellfinc", ["序号"])
	_pnames("movetick", [])
	_pnames("danmaku", [])
	_pnames("starter", [])
	_chk(PresetTriggers.params_of("no_such") == [] and not PresetTriggers.has("no_such"), "FS2 未登记预设：形参表=[]、has=false")
	## —— FS3 预设等级（作者口径：角色(符卡)<章节<场地<关卡）——
	_all_level(["movetick", "statictick", "slowtick", "fasttick", "movestart", "staticstart", "slowstart",
		"faststart", "danmaku", "deathrattle", "dmapproach", "dmif", "smif"], PresetTriggers.LV_CHARA, "角色触发器 13 个")
	_all_level(["spelltick", "spellstart", "spellfin", "spelltickc", "spellstartc", "spellfinc"], PresetTriggers.LV_CHARA, "符卡触发器 6 个")
	_all_level(["starter", "finner", "ticker", "next", "threshold", "feedback"], PresetTriggers.LV_CHAPTER, "章节触发器 6 个")
	_all_level(["stage", "settle"], PresetTriggers.LV_LEVEL, "关卡级 2 个")
	_chk(PresetTriggers.names_of_level(PresetTriggers.LV_FIELD).is_empty(), "FS3 场地级预设暂无（策划案没有场地触发器）")
	_chk(PresetTriggers.level_of("no_such") == -1, "FS3 未登记预设 level_of=-1（实测 %d）" % PresetTriggers.level_of("no_such"))
	## —— FS4 预设名与现有运行时标识同名（日后适配零改名）——
	var parsed: Array = ChapterData.parse_triggers("starter:toast(开场);threshold:chaptertime>=60=toast(到位);feedback:hit=toast(x);ticker:toast(y)")
	var pmiss := PackedStringArray()
	for tr in parsed:
		if not PresetTriggers.has(str(tr["type"])):
			pmiss.append(str(tr["type"]))
	_chk(parsed.size() == 4 and pmiss.is_empty(), "FS4a 章节文本触发器解析出的类型名均在预设表（缺：%s）" % ("/".join(pmiss) if not pmiss.is_empty() else "无"))
	var missing := PackedStringArray()
	for t in ["starter", "finner", "stage", "settle", "next", "ticker", "threshold", "feedback"]:
		if not PresetTriggers.has(t):
			missing.append(t)
	_chk(missing.is_empty(), "FS4b ChapterFlow 现用八个类型名全部在预设表（缺：%s）" % ("/".join(missing) if not missing.is_empty() else "无"))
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
	_chk(not FlowScript.rule_allows(3, 0, 1), "FS6c 章节上：关卡级触发器节点不放行（例外只针对操作）")
	_chk(not FlowScript.rule_allows(0, 3, 2), "FS6d 场地上：关卡操作不放行（例外仅章节）")
	_chk(not FlowScript.rule_allows(1, 0, 0), "FS6e 角色上：章节级触发器节点不放行（触发者不能僭越实体）")
	_chk(FlowScript.rule_allows(3, 3, 3), "FS6f 关卡上：全部放行")
	## —— FS7 脚本数据形态（触发器节点→操作节点）——
	var blank := FlowScript.make("always_run", "", {}, [{"op": "toast", "args": ["必定触发"]}])
	_chk(blank.is_always() and blank.trigger_level() == PresetTriggers.LV_CHARA,
		"FS7a 触发器节点留空=true（必定触发）·等级=角色级")
	_chk(blank.allowed_mounts() == ["chara", "spell", "chapter", "field", "level"],
		"FS7b 留空触发器的脚本可挂全部五类实体（实测 %s）" % str(blank.allowed_mounts()))
	var generic := FlowScript.make("reflect_near", "dmapproach", {"距离数字": "60"}, [{"op": "reflex", "args": [""]}])
	_chk(generic.level() == PresetTriggers.LV_CHARA and generic.allowed_mounts().size() == 5,
		"FS7c 角色级脚本（dmapproach→reflex）可挂全部五类实体——一个触发器节点为不同种类实体共用")
	var chap := FlowScript.make("ch_greet", "starter", {}, [{"op": "toast", "args": ["道中"]}])
	_chk(not chap.mount_allowed("chara") and not chap.mount_allowed("spell") and chap.mount_allowed("chapter")
			and chap.mount_allowed("field") and chap.mount_allowed("level"),
		"FS7d 章节级脚本（starter→toast）不可挂角色/符卡·可挂章节/场地/关卡")
	var exc := FlowScript.make("ch_dialog", "starter", {}, [{"op": "dialog", "args": ["", ""]}])
	_chk(exc.mount_allowed("chapter") and not exc.mount_allowed("chara") and not exc.mount_allowed("field")
			and exc.mount_allowed("level"), "FS7e 章节+关卡操作 dialog：章节可挂（例外）·角色/场地不可·关卡可挂")
	## 章节+关卡操作的脚本挂到角色上：触发器节点（starter 章节级）与操作节点（dialog 关卡级）各越界一条
	var vc: PackedStringArray = exc.level_violations("chara")
	_chk(vc.size() == 2 and str(vc[0]).contains("starter") and str(vc[1]).contains("dialog")
			and exc.level_violations("chapter").is_empty() and exc.level_violations("field").size() == 1
			and exc.level_violations("nope").size() == 1,
		"FS7f 越界明细按节点点名（角色 2 条=触发器节点+操作节点/章节 0 条/场地 1 条/未知实体 1 条；实测角色 %d 条）" % vc.size())
	_chk(str(exc.level_violations("field")[0]).contains("dialog") and str(exc.level_violations("field")[0]).contains("场地"),
		"FS7f2 明细文案含操作名与挂载实体名（%s）" % str(exc.level_violations("field")[0]))
	var bad_trig := FlowScript.make("x", "stage", {}, [])
	_chk(not bad_trig.mount_allowed("chapter") and bad_trig.mount_allowed("level")
			and str(bad_trig.level_violations("chapter")[0]).contains("stage"),
		"FS7g 关卡级触发器节点 stage：章节不可挂·关卡可挂·明细点名 stage")
	## —— FS8 字典往返 + 既有步骤形态 ——
	var src := FlowScript.make("round", "threshold", {"条件": "chaptertime>=60"},
		[{"op": "danmaku", "args": ["demo_aimed", "closest()"]}, {"op": "toast", "args": ["到位"]}])
	var back := FlowScript.from_dict(JSON.parse_string(JSON.stringify(src.to_dict())))
	_chk(back.to_dict() == src.to_dict(), "FS8 to_dict→JSON→from_dict 往返相等")
	_chk(back.op_step(0) == {"op": "danmaku", "arg": "demo_aimed", "params": "closest()"},
		"FS8b 操作节点→既有步骤形态 {op,arg,params}（FlowSignature 形参序；实测 %s）" % str(back.op_step(0)))
	## —— FS9 静态检查 ——
	var v1 := FlowScript.make("v", "no_such_preset", {}, [{"op": "no_such_op", "args": []}, {"op": "", "args": []}])
	var issues := v1.validate()
	_chk(issues.size() == 3, "FS9 validate：未登记预设/未登记操作/空操作名各一条（实测 %d 条：%s）" % [issues.size(), "｜".join(issues)])
	var v2i := FlowScript.make("v2", "threshold", {}, []).validate()
	_chk(v2i.size() == 1 and str(v2i[0]).contains("条件"), "FS9b validate：threshold 未填「条件」提示（%s）" % "｜".join(v2i))
	_chk(blank.validate().is_empty() and src.validate().is_empty(), "FS9c 合规脚本 validate 无提示")
	## —— NG1 节点图存读对称（此前存盘丢 func_op/out_dtype/dtype/hint——函数节点重开失去身份）——
	var NG: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/node_graph.gd")
	var g: Control = NG.new()
	add_child(g)
	g.size = Vector2(1200, 600)
	var t0: String = g.add_node("trig", Vector2(40, 80))
	var p1: String = g.add_node("prop", Vector2(360, 80))
	var s1: String = g.add_node("tsel", Vector2(680, 80))
	var f1: String = g.add_node("func", Vector2(960, 80))
	var fn: Dictionary = g.get_node_by_id(f1)
	fn["func_op"] = "danmaku"
	fn["title"] = "函数：danmaku"
	fn["params"] = [{"name": "事件", "kind": "value", "value": "demo_aimed", "from": "", "dtype": "any",
			"hint": "释放的弹幕事件名", "dflt": ""},
		{"name": "目标", "kind": "value", "value": "", "from": s1, "dtype": "flow", "gen_used": true,
			"hint": "角色定位器", "dflt": ""}]
	g.try_connect(t0, p1, 0)
	g.try_connect(p1, s1, 0)
	var txt: String = g.serialize()
	var g2: Control = NG.new()
	add_child(g2)
	var ok_load: bool = g2.deserialize(txt)
	var f2: Dictionary = g2.get_node_by_id(f1)
	var pr2: Dictionary = g2.get_node_by_id(p1)
	var ts2: Dictionary = g2.get_node_by_id(s1)
	_chk(ok_load and g2.nodes.size() == 4, "NG1 节点图存→读：4 个节点全部读回")
	_chk(str(f2.get("func_op", "")) == "danmaku" and str(f2.get("title", "")) == "函数：danmaku",
		"NG1a 函数节点读回保留 func_op=danmaku 与标题（实测 func_op=%s）" % str(f2.get("func_op", "")))
	var fp: Array = f2.get("params", [])
	_chk(fp.size() == 2 and str(fp[1].get("from", "")) == s1 and str(fp[1].get("dtype", "")) == "flow"
			and bool(fp[1].get("gen_used", false)) and str(fp[0].get("hint", "")) == "释放的弹幕事件名"
			and str(fp[0].get("value", "")) == "demo_aimed",
		"NG1b 函数节点形参读回保留外供线/端口类型/泛型标红/提示/值")
	_chk(str(pr2.get("out_dtype", "")) == "prop" and str((ts2.get("params", []) as Array)[0].get("dtype", "")) == "prop"
			and str((pr2.get("params", []) as Array)[0].get("from", "")) == t0,
		"NG1c 输出口形状与输入口类型读回保留（命题三角）·连线读回保留")
	var g3: Control = NG.new()
	add_child(g3)
	var old_ok: bool = g3.deserialize("{\"format\":\"thx_flow_v1\",\"nodes\":[{\"id\":\"a\",\"type\":\"trig\",\"title\":\"触发器的信号\",\"top_open\":false,\"pos\":[1,2],\"params\":[{\"name\":\"信号\",\"kind\":\"value\",\"value\":\"starter\",\"from\":\"\"}]}]}")
	var on: Dictionary = g3.get_node_by_id("a")
	_chk(old_ok and str(on.get("out_dtype", "")) == "flow" and str((on.get("params", []) as Array)[0].get("dtype", "")) == "flow",
		"NG1d 旧格式文件（无新字段）仍可读，缺省回落流程形")
	for gg in [g, g2, g3]:
		gg.queue_free()
	print("FLOWSCRIPT_DONE fails=%d" % _fails.size())
	get_tree().quit(1 if _fails.size() > 0 else 0)
