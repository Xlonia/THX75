extends Node
## m156_clip_probe —— A1 深挖：新建弹幕片段"应该出现却未出现"全链取证
## H1 页签切换失败 / H2 页容器塌缩 / H4 素材库双击跳错页 / H5 _tl_add_clip 重入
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
	print("=== M156 probe ===")
	ed._on_ws_selected("clip") ## 作者进剪辑 ws
	await get_tree().process_frame
	await get_tree().process_frame
	print("H0 默认页 clipview visible=%s | clip page visible=%s" % [
		ed._pages["clipview"].visible, ed._pages["clip"].visible])
	## H5：点「＋新建片段」（_tl_add_clip 全链）
	ed._tl_add_clip()
	await get_tree().process_frame
	await get_tree().process_frame
	print("H5 after _tl_add_clip: clipview vis=%s clip vis=%s sel=%d clips=%d" % [
		ed._pages["clipview"].visible, ed._pages["clip"].visible,
		ed._clip_sel, GameGlobals.editor_clips.size()])
	## H2：中央 clip 页与详情几何（页宿主 ScrollContainer→HSplit→详情）
	var pc: Control = ed._pages["clip"]
	print("H2 page size=%s scroll_child=%s" % [pc.size,
		"null" if pc.get_child_count() == 0 else pc.get_child(0).get_class()])
	if ed._clip_detail != null and ed._clip_detail.is_visible_in_tree():
		print("H2 detail visible size=%s children=%d" % [ed._clip_detail.size, ed._clip_detail.get_child_count()])
	else:
		print("H2 !! detail 不可见（visible_in_tree=false）——片段剪辑画面未出现实锤")
	## H4：素材库片段双击路径（_on_asset_cat_activated 不切页签=跳到 clipview）
	ed._on_ws_selected("clip") ## 复位（回 clipview 默认）
	await get_tree().process_frame
	var before: Control = null
	for c in ed._pages.keys():
		if ed._pages[c].visible:
			before = ed._pages[c]
	print("H4 双击素材库片段前可见页=%s" % before.name)
	ed._asset_mode = "片段"
	ed._on_asset_cat_activated(0) ## 模拟素材库片段双击
	await get_tree().process_frame
	var after: Control = null
	for c in ed._pages.keys():
		if ed._pages[c].visible:
			after = ed._pages[c]
	print("H4 双击后可见页=%s（应=clip 片段管理——若=clipview 即跳错页实锤）" % after.name)
	print("=== END ===")
	get_tree().quit()
