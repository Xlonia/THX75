extends Node
## m155_clip_probe —— A1 取证：片段新建/编辑作者路径
func _ready() -> void:
	var ed: Control = (load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd") as GDScript).new()
	var wrapc := Control.new()
	wrapc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(wrapc)
	wrapc.add_child(ed)
	ed.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	await get_tree().process_frame
	print("=== CLIP probe ===")
	## 作者路径：剪辑 ws → 切片段管理页签 → 新建
	ed._on_ws_selected("clip")
	await get_tree().process_frame
	ed._ws_pick("clip") ## 片段管理页签
	await get_tree().process_frame
	print("clip page children=%d list=%s detail=%s" % [ed._pages["clip"].get_child_count(), ed._clip_list != null, ed._clip_detail != null])
	if ed._clip_list != null:
		print("  items=%d sel=%d" % [ed._clip_list.item_count, ed._clip_sel])
		var n0: int = GameGlobals.editor_clips.size()
		ed._on_clip_btn("新建")
		await get_tree().process_frame
		print("after 新建: clips=%d(+%d) sel=%d list_items=%d" % [GameGlobals.editor_clips.size(), GameGlobals.editor_clips.size() - n0, ed._clip_sel, ed._clip_list.item_count])
		## 编辑：帧格条选中 tick→安放事件
		var cd: ClipData = GameGlobals.editor_clips[ed._clip_sel]
		print("  new clip=%s len=%d end=%d ticks=%s" % [cd.clip_name, cd.length_ticks, cd.end_tick, cd.ticks])
		if not events_check(ed):
			print("  （事件表空——素材库弹幕类别可选取）")
	## 片段页可见性：中央页签顺序（剪辑预览默认在前？）
	print("_WS_TABS clip=", ed._WS_TABS["clip"])
	print("=== END ===")
	get_tree().quit()

func events_check(_ed: Control) -> bool:
	return false
