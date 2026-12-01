extends Node
## m151_dm_probe —— #1 弹幕参数面板取证（作者验收：新建后没有参数/运动/使用者修改）
## 实量：切弹幕 ws → 底坞 _tabs 几何/页数/表单控件 → 新建事件后刷新态 → dump
func _ready() -> void:
	var ed: Control = (load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd") as GDScript).new()
	var wrapc := Control.new()
	wrapc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(wrapc)
	wrapc.add_child(ed)
	ed.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_window().size = Vector2i(1280, 800)
	await get_tree().process_frame
	await get_tree().process_frame
	print("=== DM_WS probe ===")
	ed._on_ws_selected("danmaku")
	await get_tree().process_frame
	await get_tree().process_frame
	var bc: VBoxContainer = ed._shell_v2.bottom_dock()
	print("bottom_dock children=%d" % bc.get_child_count())
	for c in bc.get_children():
		print("  bc child=%s visible=%s size=%s" % [c.get_class(), c.visible, c.size])
		if c.get_child_count() > 0 and c is HBoxContainer:
			var brow: HBoxContainer = c
			for cc in brow.get_children():
				print("    brow child=%s name=%s size=%s vsize_flags=%d" % [cc.get_class(), cc.name, cc.size, cc.size_flags_vertical])
	var tabs: TabContainer = ed._tabs
	print("_tabs parent=%s visible=%s size=%s tab_count=%d" % [
		"null" if tabs.get_parent() == null else tabs.get_parent().get_class(), tabs.visible, tabs.size, tabs.get_tab_count()])
	if tabs.get_tab_count() > 0:
		var cur: Control = tabs.get_tab_control(tabs.current_tab)
		print("  cur tab=%s children=%d size=%s" % [cur.name, cur.get_child_count(), cur.size])
	## 新建事件（走真实按钮路径）
	var n0: int = ed.events.size()
	ed._on_list_btn("新增")
	await get_tree().process_frame
	print("after 新增: events=%d(+%d) tab_count=%d" % [ed.events.size(), ed.events.size() - n0, tabs.get_tab_count()])
	var cur2: Control = tabs.get_tab_control(tabs.current_tab) if tabs.get_tab_count() > 0 else null
	if cur2 != null:
		var n_le := 0
		var stack: Array = [cur2]
		while not stack.is_empty():
			var c: Node = stack.pop_back()
			if c is LineEdit:
				n_le += 1
			stack.append_array(c.get_children())
		print("  cur tab=%s LineEdit=%d size=%s" % [cur2.name, n_le, cur2.size])
	## 使用者反查栏
	print("_event_users_panel?=", ed._event_users_panel != null)
	print("=== END ===")
	get_tree().quit()
