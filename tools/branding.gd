extends SceneTree


func _initialize():
	var logo := Image.new()
	var base := "res://assets/branding/"
	var err := logo.load_svg_from_string(FileAccess.get_file_as_string(base + "logo.svg"), 0.5)
	if err or logo.save_png(base + "splash.png"):
		quit(1)
		return
	var icon := Image.new()
	err = icon.load_svg_from_string(FileAccess.get_file_as_string(base + "icon.svg"), 2.0)
	if err:
		quit(1)
		return
	var sizes := [16, 24, 32, 48, 64, 128, 256]
	var ico := FileAccess.open(base + "icon.ico", FileAccess.WRITE)
	ico.store_32(65536)
	ico.store_16(sizes.size())
	var frames := PackedByteArray()
	for size in sizes:
		var frame := icon.duplicate() as Image
		frame.resize(size, size, Image.INTERPOLATE_LANCZOS)
		var png := frame.save_png_to_buffer()
		ico.store_32((size % 256) * 257)
		ico.store_16(1)
		ico.store_16(32)
		ico.store_32(png.size())
		ico.store_32(6 + sizes.size() * 16 + frames.size())
		frames.append_array(png)
	ico.store_buffer(frames)
	quit()
