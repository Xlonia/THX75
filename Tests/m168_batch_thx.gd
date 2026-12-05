extends Node
## m168_batch_thx —— 批量转换一次性探针（作者令：THX75 现有片段+GameKit 模板→.thx 代码态落库）
func _ready() -> void:
	print("=== M168_BATCH_THX START ===")
	var ed: Control = (load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd") as GDScript).new()
	## ① THX75 官方片段（部署源 gameAssetBase/danmaku_clip.csv）→ gameAssetBase/clips_thx/
	GameGlobals.editor_clips = ClipData.parse_csv(FileAccess.get_file_as_string("res://gameAssetBase/danmaku_clip.csv"))
	var n1: int = ed._convert_clips_to_thx("res://gameAssetBase/clips_thx")
	print("[1] THX75 官方片段 → gameAssetBase/clips_thx/：%d 个 .thx" % n1)
	## ② GameKit 模板片段（内核 data 基线）→ kit data/clips_thx/（随内核仓=模板库）
	var kit_csv := THXKit.kpath("res://addons/thx_gamekit/data/danmaku_clip.csv")
	if FileAccess.file_exists(kit_csv):
		GameGlobals.editor_clips = ClipData.parse_csv(FileAccess.get_file_as_string(kit_csv))
		var n2: int = ed._convert_clips_to_thx(THXKit.kpath("res://addons/thx_gamekit/data/clips_thx"))
		print("[2] GameKit 模板片段 → data/clips_thx/：%d 个 .thx" % n2)
	else:
		print("[2] 内核模板 danmaku_clip.csv 不存在（跳过）")
	## ③ 头抽样验证
	var da := DirAccess.open("res://gameAssetBase/clips_thx")
	if da != null:
		da.list_dir_begin()
		var f := da.get_next()
		var chk := 0
		while f != "" and chk < 3:
			if f.ends_with(".thx"):
				var txt := FileAccess.get_file_as_string("res://gameAssetBase/clips_thx/" + f)
				var role := "?"
				if txt.begins_with("THX1"):
					var doc: Variant = JSON.parse_string(txt.substr(5).strip_edges())
					if doc is Dictionary:
						role = str((doc as Dictionary).get("role", "?"))
				print("[3] 抽样 %s → role=%s" % [f, role])
				chk += 1
			f = da.get_next()
	print("=== M168_BATCH_THX END ===")
	get_tree().quit()
