extends SceneTree
## Writes the license texts that must go with every copy of the engine.
func _init() -> void:
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE); f.store_string("This game runs on the Godot Engine.\n\n" + Engine.get_license_text() + "\n\nThe engine contains work by others:\n")
	for c in Engine.get_copyright_info():
		f.store_string("\n" + c.name + "\n"); for p in c.parts: f.store_string("  License: %s\n" % p.license); for w in p.copyright: f.store_string("  (c) %s\n" % w)
	var l := Engine.get_license_info(); for n in l: f.store_string("\n---- %s ----\n%s\n" % [n, l[n]])
	quit()
