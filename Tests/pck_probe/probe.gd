extends SceneTree
## pck_probe v6 —— m129e 导出核验：扩展 dll 在包+battle_arena 文本态+Players 列举
func _init() -> void:
	var ok := ProjectSettings.load_resource_pack("D:/Hyomumoene/game/th75/dist/export_probe/THX75.pck")
	print("LOAD_PACK=", ok)
	print("FE dll=", FileAccess.file_exists("res://project_ext/bin/th75ext.template_release.dll"))
	print("FE gde=", FileAccess.file_exists("res://project_ext/th75ext.gdextension"))
	var ba := FileAccess.get_file_as_string("res://addons/thxgamekit/kit/addons/keshinozo/versus/battle_arena.gd")
	print("BA len=", ba.length(), " instantiate=", ba.contains("ClassDB.instantiate(\"Th75BulletHashCpp\")"))
	var pl := DirAccess.open("res://Players/Battle/Chars")
	if pl != null:
		pl.list_dir_begin()
		var n := 0
		var f := pl.get_next()
		while f != "":
			if f.ends_with(".import"):
				n += 1
			f = pl.get_next()
		pl.list_dir_end()
		print("PLAYERS sidecars=", n)
	print("FE chara png sidecar=", FileAccess.file_exists("res://Players/Battle/Chars/Marisa.PNG.import"))
	quit()
