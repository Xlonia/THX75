extends SceneTree
func _init() -> void:
	var enums := ClassDB.class_get_enum_list("ZIPPacker", true)
	print("ENUMS=", enums)
	var consts := ClassDB.class_get_integer_constant_list("ZIPPacker", true)
	print("CONSTS=", consts)
	var methods := ClassDB.class_get_method_list("ZIPPacker", true)
	var names := []
	for m in methods:
		names.append(m.name)
	print("METHODS=", names)
	quit()
