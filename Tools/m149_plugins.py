# -*- coding: utf-8 -*-
"""m149_plugins —— 验收#7 遗留四件套（作者 1201 二轮反馈）
①可用插件注册表：register 无论启用与否都记录+重启扫 mods manifest——关闭的插件
  不再从清单消失
②主页插件面板：GameKit 标题画面（打开编辑器前）即可开关插件
③项目文件插件信息：thxp/thxe/thx 包内 manifest.json={"plugins":{id:bool}}（随签名链）
④打开校验：项目依赖插件与当前启用不符=自绘警告面板（仍要打开/取消）
"""
import io

KIT = 'addons/thxgamekit/kit/addons/thx_gamekit/core/kit.gd'
TM = 'addons/thxgamekit/kit/addons/thx_gamekit/editor/title_menu.gd'
ED = 'addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd'

# ============ ① kit.gd 可用注册表 + mods manifest 扫描 ============
t = io.open(KIT, encoding='utf-8').read()
old = '''var _content_plugins: Dictionary = {} ## 插件id → 内容域数组

func register_content_plugin(id: String, domains: Array) -> void:
	## 【m148 验收#7】插件启用开关（项目设置→插件——cfg 关闭则不注册）
	if scenario_cfg.get("plugin_enabled", {}).get(id, true) == false:
		return
	_content_plugins[id] = domains
	print("[THXKit] 内容域注册：%s → %s" % [id, str(domains)])

func content_plugin_ids() -> Array:
	return _content_plugins.keys()'''
assert old in t, 'plugin registry anchor'
new = '''var _content_plugins: Dictionary = {} ## 插件id → 内容域数组
var _known_plugins: Dictionary = {} ## 【m149 #7】可用插件注册表（id→domains——无论启用与否都记录）

func register_content_plugin(id: String, domains: Array) -> void:
	## 【m148 验收#7】插件启用开关（项目设置→插件——cfg 关闭则不注册）
	## 【m149 #7】注册请求=可用性证据：先入可用注册表（关闭后清单不消失）
	_known_plugins[id] = domains
	if scenario_cfg.get("plugin_enabled", {}).get(id, true) == false:
		print("[THXKit] 内容域插件 %s 已在配置中关闭（不激活——可在主页/项目设置重新启用）" % id)
		return
	_content_plugins[id] = domains
	print("[THXKit] 内容域注册：%s → %s" % [id, str(domains)])

func known_plugin_ids() -> Array:
	return _known_plugins.keys()

func scan_available_plugins() -> void:
	## 【m149 #7 作者令"每次重启时扫描可用与启用插件"】扫 mods/*.thx 的
	## manifest.json plugins 声明并入可用注册表（包声明=可用证据——即使
	## 插件主体未注册代码也能在清单中可见可启用）
	for dir_path in MOD_DIRS:
		var dir := DirAccess.open(dir_path)
		if dir == null:
			continue
		dir.list_dir_begin()
		var f := dir.get_next()
		while f != "":
			if f.ends_with(".thx"):
				var zr := ZIPReader.new()
				if zr.open(dir_path.path_join(f)) == OK and zr.get_files().has("manifest.json"):
					var parsed: Variant = JSON.parse_string(zr.read_file("manifest.json").get_string_from_utf8())
					if parsed is Dictionary:
						for pid in (parsed as Dictionary).get("plugins", []):
							if not _known_plugins.has(str(pid)):
								_known_plugins[str(pid)] = (parsed as Dictionary).get("domains", {}).values()
				zr.close()
			f = dir.get_next()
		dir.list_dir_end()'''
t = t.replace(old, new)
# _ready 尾部挂扫描（运行态——编辑器主屏 hint 跳过批量 IO）
old = '''	_load_official_timelines() ## 【m90 主屏 tab 修复（作者：只有少数字幕）】'''
assert old in t
t = t.replace(old, '''	_load_official_timelines() ## 【m90 主屏 tab 修复（作者：只有少数字幕）】
	if not Engine.is_editor_hint():
		scan_available_plugins() ## 【m149 #7】可用插件清单（mods manifest 声明——重启扫描）''')
io.open(KIT, 'w', encoding='utf-8', newline='\n').write(t)
print('kit registry ok')

# ============ ② title_menu.gd 主页插件面板 ============
t = io.open(TM, encoding='utf-8').read()
old = '''	{"id": "options", "label": "选项"},'''
assert old in t
t = t.replace(old, '''	{"id": "options", "label": "选项"},
	{"id": "plugins", "label": "插件"},''')
old = '''		"options":
			_open_options()'''
assert old in t
t = t.replace(old, '''		"options":
			_open_options()
		"plugins":
			_open_plugins() ## 【m149 #7 作者令：插件设置放打开编辑器前=主页】''')
# 面板函数（挂 _open_options 之后）
old = 'func _content_row(kind: String, label: String) -> HBoxContainer:'
assert old in t
new = '''func _open_plugins() -> void:
	## 【m149 #7】主页插件面板——可用清单（代码注册+mods 扫描，关闭者不消失）
	## ×启用开关（plugin_enabled→thx_kernel_cfg.json，重启生效）
	var box := _open_panel("插件 —— 内容域插件启用/关闭（重启后生效）")
	var tip := Label.new()
	tip.text = "清单=可用插件注册表（插件主体注册请求+.thx 包 manifest 声明）——关闭的插件保留在列表中。"
	tip.add_theme_font_size_override("font_size", 12)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(tip)
	var seen := {}
	var ids: Array = []
	for pid in THXKit.known_plugin_ids():
		ids.append(str(pid))
		seen[str(pid)] = true
	for pid in THXKit.content_plugin_ids():
		if not seen.has(str(pid)):
			ids.append(str(pid))
	if ids.is_empty():
		var none := Label.new()
		none.text = "（暂无插件——插件主体启动注册或 mods/*.thx manifest 声明后出现）"
		none.add_theme_font_size_override("font_size", 12)
		box.add_child(none)
	var cfg_en: Dictionary = THXKit.scenario_cfg.get("plugin_enabled", {})
	for pid2 in ids:
		var domains: Array = THXKit.content_plugin_domains(pid2)
		if domains.is_empty():
			var kd: Variant = THXKit._known_plugins.get(pid2, [])
			domains = kd if kd is Array else []
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		box.add_child(row)
		var cb := CheckBox.new()
		cb.text = pid2 + ("（内容域：%s）" % ", ".join(PackedStringArray(domains)) if not domains.is_empty() else "")
		cb.button_pressed = bool(cfg_en.get(pid2, true))
		cb.focus_mode = Control.FOCUS_NONE
		cb.toggled.connect(_on_plugin_toggled.bind(pid2))
		row.add_child(cb)
	var note := Label.new()
	note.text = "关闭=对应内容域不注册（运行与编辑器重启后生效）。项目文件保存自身插件需求，打开时与当前启用比对并警告。"
	note.add_theme_font_size_override("font_size", 12)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(note)

func _on_plugin_toggled(on: bool, pid: String) -> void:
	## 抽方法范式（多语句 lambda 缩进坑）
	var en: Dictionary = THXKit.scenario_cfg.get("plugin_enabled", {})
	en[pid] = on
	THXKit.scenario_cfg["plugin_enabled"] = en
	ContentFS.write_json("gameAssetBase/thx_kernel_cfg.json", THXKit.scenario_cfg)

func _content_row(kind: String, label: String) -> HBoxContainer:'''
t = t.replace(old, new)
io.open(TM, 'w', encoding='utf-8', newline='\n').write(t)
print('title_menu plugins ok')

# ============ ③ danmaku_editor.gd 项目文件插件信息（manifest.json 随包） ============
t = io.open(ED, encoding='utf-8').read()
old = '''	payload["danmaku_clip.csv"] = ClipData.save_csv(GameGlobals.editor_clips).to_utf8_buffer()'''
assert old in t
t = t.replace(old, '''	payload["danmaku_clip.csv"] = ClipData.save_csv(GameGlobals.editor_clips).to_utf8_buffer()
	## 【m149 #7】项目文件保存自身插件信息（manifest.json——与 .thx 同构；
	## 在 payload 内=自动进 SHA 签名链，防篡改）
	payload["manifest.json"] = JSON.stringify({"format": 2,
		"plugins": THXKit.scenario_cfg.get("plugin_enabled", {})}, "\\t").to_utf8_buffer()''')
# 项目设置分区清单改可用注册表
old = '''		var cfg_en: Dictionary = THXKit.scenario_cfg.get("plugin_enabled", {})
		for pid in THXKit.content_plugin_ids():'''
assert old in t
t = t.replace(old, '''		var cfg_en: Dictionary = THXKit.scenario_cfg.get("plugin_enabled", {})
		## 【m149 #7】清单=可用注册表（关闭者不消失）∪已激活（兜底旧路径）
		var _pg_ids: Array = []
		var _pg_seen := {}
		for pid0 in THXKit.known_plugin_ids():
			_pg_ids.append(str(pid0))
			_pg_seen[str(pid0)] = true
		for pid0 in THXKit.content_plugin_ids():
			if not _pg_seen.has(str(pid0)):
				_pg_ids.append(str(pid0))
		for pid in _pg_ids:''')
io.open(ED, 'w', encoding='utf-8', newline='\n').write(t)
print('editor manifest.json ok')

# ============ ④ _load_package 打开校验（警告面板） ============
t = io.open(ED, encoding='utf-8').read()
old = '''func _load_package(path: String) -> bool:'''
assert old in t
new = '''func _load_package(path: String, assume_ok: bool = false) -> bool:
	## 【m149 #7】打开校验：包 manifest.json 声明的启用插件 vs 当前启用——
	## 不符=自绘警告面板（仍要打开/取消）；assume_ok=警告后放行'''
t = t.replace(old, new)
# 校验逻辑插在 has_manifest 段后（签名校验前——省得先跑全套签名再拒绝）
old = '''	if not has_manifest and path.ends_with(".thxe"):
		zr.close()
		_set_status("拒载：发布包缺少完整性清单（manifest.txt）——%s" % path)
		return false'''
assert old in t
t = t.replace(old, old + '''
	## 【m149 #7】插件需求比对（项目文件自报 manifest.json.plugins）
	if files.has("manifest.json") and not assume_ok:
		var need: Variant = JSON.parse_string(zr.read_file("manifest.json").get_string_from_utf8())
		if need is Dictionary:
			var req: Dictionary = (need as Dictionary).get("plugins", {})
			var missing: Array[String] = []
			var off_ids: Dictionary = THXKit.scenario_cfg.get("plugin_enabled", {})
			for pid in req.keys():
				if bool(req[pid]) and off_ids.get(str(pid), true) == false:
					missing.append(str(pid))
			if not missing.is_empty():
				zr.close()
				_warn_pkg_plugins(path, missing)
				return false''')
# 警告面板（自绘树内——OS 弹窗卡死坑范式）
old = 'func _import_texture(path: String) -> void:'
assert old in t
new = '''func _warn_pkg_plugins(path: String, missing: Array[String]) -> void:
	## 【m149 #7】插件不符警告（自绘树内面板——编辑器嵌窗坑同族规避）
	var panel := PanelContainer.new()
	panel.name = "PkgPluginWarn"
	var wrap := MarginContainer.new()
	for m in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		wrap.add_theme_constant_override(m, 14)
	panel.add_child(wrap)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	wrap.add_child(box)
	var t := Label.new()
	t.text = "插件不匹配"
	t.add_theme_font_size_override("font_size", 18)
	box.add_child(t)
	var info := Label.new()
	info.text = "项目 %s 依赖以下已关闭的插件：\\n　%s\\n继续打开将缺少对应内容域功能（角色排布等）。" % [
		path.get_file(), "\\n　".join(missing)]
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(380, 0)
	box.add_child(info)
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 10)
	btns.alignment = BoxContainer.ALIGNMENT_END
	box.add_child(btns)
	var go_b := Button.new()
	go_b.text = "仍要打开"
	go_b.pressed.connect(func():
		panel.queue_free()
		_load_package(path, true))
	btns.add_child(go_b)
	var no_b := Button.new()
	no_b.text = "取消"
	no_b.pressed.connect(func():
		panel.queue_free()
		_set_status("已取消打开（插件不匹配）"))
	btns.add_child(no_b)
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.reset_size()

func _import_texture(path: String) -> void:'''
t = t.replace(old, new)
io.open(ED, 'w', encoding='utf-8', newline='\n').write(t)
print('load check ok')
