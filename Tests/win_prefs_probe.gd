extends Node
## =============================================================
## win_prefs_probe —— m200 编辑器窗口偏好两勾选框真窗验证（带窗口跑，不加 --headless）
## 背景：作者裁定「启动即最大化/记住上次窗口」可以但不默认——由设置里两个勾选框修改。
## 验证：默认关=窗口不变且不写文件；记住=改窗后落盘、重启还原（尺寸/最大化）；两勾选框互斥；
## 启动最大化=重启即最大化；项目设置「设置」「探针」页签非空（m135 起空页签根修）。
## 防假阳性：每次重启实例前先把窗口归中性态（1152×648 非最大化）——还原必须表现为“变了”。
## 挂载方式=独立进程同款（编辑器 Control 直挂根 Window——_in_window_mode 成立）。
## 跑完自动清理偏好文件并把窗口还原 1152×648。
## 跑法：Godot_console.exe --path . res://Tests/win_prefs_probe.tscn
## =============================================================
var _cls: GDScript = null
var _fails: PackedStringArray = []
var _base_pos := Vector2i.ZERO

func _chk(cond: bool, msg: String) -> void:
	print("WP %s %s" % ["OK  " if cond else "FAIL", msg])
	if not cond:
		_fails.append(msg)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _spawn() -> Control:
	var ed: Control = _cls.new()
	ed.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_tree().root.add_child.call_deferred(ed)
	await get_tree().process_frame
	await get_tree().process_frame
	ed.events.clear() ## 探针不动官方表（EXIT_TREE 兜底写回因工作集为空而跳过）
	return ed

func _drop(ed: Control) -> void:
	if ed != null and is_instance_valid(ed):
		ed.queue_free()
	await _frames(4)

## 窗口归中性态（与期望还原态不同——还原必须表现为“变了”）
func _neutral() -> void:
	var w := get_window()
	w.mode = Window.MODE_WINDOWED
	w.size = Vector2i(1152, 648)
	w.position = _base_pos
	await _frames(4)

func _ready() -> void:
	_cls = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd")
	## 偏好文件重定向到工程内：本测试环境的 Godot 进程写不了 user://（工作区外路径一律
	## err=12）——真实编辑器仍用默认 user://thx_gamekit/editor_prefs.json（同一段读写代码）
	_cls.editor_prefs_path = "res://Tests/_win_prefs_probe.json"
	var P: String = str(_cls.editor_prefs_path)
	_chk(P == "res://Tests/_win_prefs_probe.json", "WP0 探针前提：偏好路径已重定向到工程内（实测 %s）" % P)
	var w := get_window()
	await _frames(2)
	_base_pos = w.position
	## —— WP0：默认关——清偏好文件，启动不改窗口、不写文件；改窗也不写 ——
	await _neutral()
	if FileAccess.file_exists(P):
		DirAccess.remove_absolute(P)
	var ed: Control = await _spawn()
	_chk(w.mode == Window.MODE_WINDOWED and w.size == Vector2i(1152, 648),
		"WP0 默认关：窗口保持 1152×648 非最大化（实测 %s mode=%d）" % [str(w.size), w.mode])
	_chk(not FileAccess.file_exists(P), "WP0 默认关：不写偏好文件")
	w.size = Vector2i(1200, 700)
	await get_tree().create_timer(0.8).timeout
	_chk(not FileAccess.file_exists(P), "WP0 默认关：改窗后仍不写偏好文件")
	## —— WP1：勾「记住上次」→ 改窗 → 延迟落盘 ——
	ed._set_editor_pref("win_remember", true)
	_chk(FileAccess.file_exists(P), "WP1 偏好文件可写（user://thx_gamekit 首次运行自动建目录）")
	w.size = Vector2i(1300, 720)
	await get_tree().create_timer(0.9).timeout
		str(_cls.EDITOR_PREFS_PATH) if false else "n/a"])
	var p1: Dictionary = ed._load_editor_prefs()
	var s1: Array = p1.get("win_size", [])
	_chk(s1.size() == 2 and int(s1[0]) == 1300 and int(s1[1]) == 720,
		"WP1 记住上次：改窗后落盘 win_size=[1300,720]（实测 %s）" % str(s1))
	## —— WP2：重启还原尺寸（先归中性态 1152×648） ——
	await _drop(ed)
	await _neutral()
	var ed2: Control = await _spawn()
	_chk(w.size == Vector2i(1300, 720), "WP2 重启还原窗口尺寸=1300×720（中性态 1152×648 后启动；实测 %s）" % str(w.size))
	## —— WP3：最大化记忆 ——
	w.mode = Window.MODE_MAXIMIZED
	await get_tree().create_timer(0.9).timeout
	var p3: Dictionary = ed2._load_editor_prefs()
	_chk(bool(p3.get("win_max", false)), "WP3 最大化后落盘 win_max=true（实测 %s）" % str(p3.get("win_max")))
	await _drop(ed2)
	await _neutral()
	var ed3: Control = await _spawn()
	_chk(w.mode == Window.MODE_MAXIMIZED, "WP3 重启还原最大化（中性态后启动；实测 mode=%d）" % w.mode)
	## —— WP4：项目设置页签非空 + 两勾选框回读 + 互斥 ——
	ed3._open_project_settings()
	await _frames(4)
	var tabs: TabContainer = ed3._proj_tabs
	var titles: PackedStringArray = []
	for i in tabs.get_tab_count():
		titles.append(tabs.get_tab_title(i))
	_chk(titles.size() == 5, "WP4 项目设置五个页签（实测 %d：%s）" % [titles.size(), "/".join(titles)])
	for ti in [1, 2]:
		var pg: Control = tabs.get_child(ti) as Control
		## 页签内容非空：页=ScrollContainer（自身最小高恒 0——量其内层 VBox 的最小高）
		var inner: Control = pg.get_child(0) as Control if pg != null and pg.get_child_count() > 0 else null
		_chk(inner != null and inner.get_combined_minimum_size().y > 40.0,
			"WP4 页签「%s」非空（内层子节点 %d·内层最小高 %s）" % [tabs.get_tab_title(ti),
			inner.get_child_count() if inner != null else -1,
			str(inner.get_combined_minimum_size().y) if inner != null else "-"])
	tabs.current_tab = 1
	await _frames(3)
	var cbm: CheckBox = tabs.find_child("WinStartMax", true, false)
	var cbr: CheckBox = tabs.find_child("WinRemember", true, false)
	_chk(cbm != null and cbr != null, "WP4 设置页存在「启动时最大化窗口」「记住上次窗口尺寸与最大化状态」两个勾选框")
	_chk(cbr != null and cbr.button_pressed and cbm != null and not cbm.button_pressed,
		"WP4 勾选态回读：记住=勾选、启动最大化=未勾")
	_chk(cbm != null and cbm.is_visible_in_tree() and cbr != null and cbr.is_visible_in_tree()
			and ed3._proj_win.get_visible_rect().encloses(cbm.get_global_rect())
			and ed3._proj_win.get_visible_rect().encloses(cbr.get_global_rect()),
		"WP4 两勾选框在设置窗可视区内（%s / %s）" % [str(cbm.get_global_rect()) if cbm != null else "-",
			str(cbr.get_global_rect()) if cbr != null else "-"])
	await _shot_settings(ed3)
	if cbm != null:
		cbm.button_pressed = true
	await _frames(2)
	var p4: Dictionary = ed3._load_editor_prefs()
	_chk(cbr != null and not cbr.button_pressed and not bool(p4.get("win_remember", true))
			and bool(p4.get("win_start_max", false)),
		"WP4 互斥：勾「启动最大化」→「记住上次」自动取消并落盘（实测 remember=%s start_max=%s）" % [
			str(p4.get("win_remember")), str(p4.get("win_start_max"))])
	ed3._proj_win_hide()
	## —— WP5：启动最大化 ——
	await _drop(ed3)
	await _neutral()
	var ed4: Control = await _spawn()
	_chk(w.mode == Window.MODE_MAXIMIZED, "WP5 勾「启动最大化」→ 重启即最大化（中性态后启动；实测 mode=%d）" % w.mode)
	## —— 清理：偏好文件删除 + 窗口还原 ——
	await _drop(ed4)
	if FileAccess.file_exists(P):
		DirAccess.remove_absolute(P)
	await _neutral()
	print("WINPREFS_DONE fails=%d" % _fails.size())
	get_tree().quit(1 if _fails.size() > 0 else 0)

## 设置窗截图（整屏抓图裁设置窗区域——平台不支持则跳过）
func _shot_settings(ed: Control) -> void:
	var win: Window = ed._proj_win
	var img: Image = DisplayServer.screen_get_image(DisplayServer.window_get_current_screen(win.get_window_id()))
	if img == null or img.is_empty():
		print("WP SKIP 截图：screen_get_image 不可用")
		return
	var r := Rect2i(win.position, win.size).intersection(Rect2i(Vector2i.ZERO, Vector2i(img.get_width(), img.get_height())))
	if r.size.x < 20 or r.size.y < 20:
		print("WP SKIP 截图：设置窗区域无效 %s" % str(r))
		return
	var dir := ProjectSettings.globalize_path("res://Tests/_shots") ## 工程内（本环境 Godot 写不了工作区外）
	DirAccess.make_dir_recursive_absolute(dir)
	img.get_region(r).save_png(dir + "/m200_settings_window.png")
	print("WP SHOT %s rect=%s" % [dir + "/m200_settings_window.png", str(r)])
