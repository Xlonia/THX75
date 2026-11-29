extends SceneTree
## pck_probe v5 —— .gd 文件在文本态导出下的形态普查
func _init() -> void:
	ProjectSettings.load_resource_pack("D:/Hyomumoene/game/th75/dist/export_probe/THX75.pck")
	for rel in ["res://gameAssetBase/Characters.gd", "res://gameAssetBase/progess.gd",
			"res://addons/thxgamekit/kit/addons/thx_gamekit/core/kit.gd",
			"res://addons/thxgamekit/kit/addons/keshinozo/game_globals.gd"]:
		var fe := FileAccess.file_exists(rel)
		var tx := FileAccess.get_file_as_string(rel)
		print("GD|", rel.get_file(), " fe=", fe, " len=", tx.length())
	var g := DirAccess.open("res://gameAssetBase")
	if g != null:
		g.list_dir_begin()
		var names := []
		var f := g.get_next()
		while f != "":
			names.append(f)
			f = g.get_next()
		g.list_dir_end()
		print("GAB|", ",".join(names))
	quit()
