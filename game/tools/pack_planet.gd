extends SceneTree
## Last step of building the planet: squeeze its pictures (made by art/planet.py) to a quarter of the memory and put them in one file each.
##   Godot --headless --path game --script res://tools/pack_planet.gd
func _init() -> void:
	var from := ProjectSettings.globalize_path("res://").path_join("../art/tmp").simplify_path()
	if not OS.get_cmdline_user_args().has("heights"): # just the heights:  -- heights
		var jobs := [["planet_a", range(6).map(func(f): return "%s/planet_a%d.png" % [from, f])], ["planet_b", range(6).map(func(f): return "%s/planet_b%d.png" % [from, f])], ["planet_t", ["%s/tile_dunes.png" % from, "%s/tile_crags.png" % from]]]
		WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(i: int) -> void: pack(jobs[i][0], jobs[i][1]), 3))
	var h := FileAccess.open_compressed("res://assets/planet_h.z", FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD); h.store_buffer(FileAccess.get_file_as_bytes(from + "/planet_h.bin")); h.store_buffer(FileAccess.get_file_as_bytes(from + "/planet_m.bin")); h.close(); quit()
func pack(name: String, files: Array) -> void:
	var f := FileAccess.open_compressed("res://assets/%s.z" % name, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD); var t := Time.get_ticks_msec()
	for p in files:
		var im := Image.load_from_file(p); im.convert(Image.FORMAT_RGBA8); im.generate_mipmaps(); var e := im.compress(Image.COMPRESS_ASTC, Image.COMPRESS_SOURCE_GENERIC, Image.ASTC_FORMAT_4x4)
		if p == files[0]: f.store_32(files.size()); f.store_32(im.get_width()); f.store_32(im.get_format()); f.store_32(im.get_data_size()); print(name, " ", im.get_width(), " format ", im.get_format(), " ", im.get_data_size() / 1048576, " MB, error ", e)
		f.store_buffer(im.get_data())
	print("PACKED ", name, " in ", Time.get_ticks_msec() - t, " ms")
