extends Node
## m162_probe —— 片段工作区不出现+拖入 null 取证
func _ready() -> void:
	var ed: Control = (load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd") as GDScript).new()
	var wrapc := Control.new()
	wrapc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(wrapc)
	wrapc.add_child(ed)
	ed.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	await get_tree().process_frame
	print("=== M162 ===")
	## 假设 A：工作集已有片段（部署种子）→切片段页→详情是否出现
	ed._on_ws_selected("clip")
	ed._ws_pick("clip")
	await get_tree().process_frame
	print("A 工作集=%d sel=%d rsel=%d detail_children=%d" % [
		GameGlobals.editor_clips.size(), ed._clip_sel, ed._clip_rsel,
		ed._clip_detail.get_child_count() if ed._clip_detail != null else -1])
	## 假设 B：删除一个片段→详情/工作区状态
	ed._on_clip_btn("删除")
	await get_tree().process_frame
	print("B 删除后 sel=%d rsel=%d detail_children=%d clips=%d" % [
		ed._clip_sel, ed._clip_rsel, ed._clip_detail.get_child_count() if ed._clip_detail != null else -1,
		GameGlobals.editor_clips.size()])
	## 假设 C：素材库片段 payload——THXKit.clips 兜底循环是否漏 metadata→null
	ed._asset_mode = "片段"
	ed._asset_cat("片段")
	await get_tree().process_frame
	var nulls := 0
	var total := 0
	for i in ed._assets.item_count:
		var nm := str(ed._assets.get_item_metadata(i))
		total += 1
		if nm == "" or nm == "<null>" or nm == "null":
			nulls += 1
	print("C 片段类别 total=%d 无metadata=%d（这些拖入=null 实锤）" % [total, nulls])
	var pv: Dictionary = ed._asset_payload(0)
	print("C payload[0]=%s" % str(pv))
	print("=== END ===")
	get_tree().quit()
