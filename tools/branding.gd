extends SceneTree


func _blur_alpha(src: Image, radius: int) -> Image:
	var w := src.get_width()
	var h := src.get_height()
	var tmp := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var span := float(radius * 2 + 1)
	for y in h:
		for x in w:
			var acc := 0.0
			for dx in range(-radius, radius + 1):
				var sx := clampi(x + dx, 0, w - 1)
				acc += src.get_pixel(sx, y).a
			tmp.set_pixel(x, y, Color(0.02, 0.09, 0.08, acc / span))
	for y in h:
		for x in w:
			var acc := 0.0
			for dy in range(-radius, radius + 1):
				var sy := clampi(y + dy, 0, h - 1)
				acc += tmp.get_pixel(x, sy).a
			out.set_pixel(x, y, Color(0.02, 0.09, 0.08, minf(0.75, acc / span * 0.85)))
	return out


func _initialize():
	var base := "res://assets/branding/"
	var splash := Image.new()
	var bg_bytes := FileAccess.get_file_as_bytes("res://assets/ui/home.png")
	if bg_bytes.is_empty() or splash.load_png_from_buffer(bg_bytes):
		quit(1)
		return
	splash.convert(Image.FORMAT_RGBA8)
	splash.resize(1920, 1080, Image.INTERPOLATE_LANCZOS)
	var seals := Image.new()
	if seals.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/ui/seals.png")):
		quit(1)
		return
	var icon := seals.get_region(Rect2i(0,414,418,414))
	icon.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	var logo := Image.new()
	if logo.load_png_from_buffer(FileAccess.get_file_as_bytes(base + "logo.png")) or icon.save_png(base + "icon.png"):
		quit(1)
		return
	logo.resize(850, roundi(850.0 * logo.get_height() / logo.get_width()), Image.INTERPOLATE_LANCZOS)
	var pad := 16
	var padded := Image.create(logo.get_width() + pad * 2, logo.get_height() + pad * 2, false, Image.FORMAT_RGBA8)
	padded.blit_rect(logo, Rect2i(Vector2i.ZERO, logo.get_size()), Vector2i(pad, pad))
	var shadow := _blur_alpha(padded, 8)
	var dst := Vector2i((splash.get_width() - logo.get_width()) / 2, int(splash.get_height() * 0.17) - logo.get_height() / 2)
	splash.blend_rect(shadow, Rect2i(Vector2i.ZERO, shadow.get_size()), dst - Vector2i(pad, pad - 5))
	splash.blend_rect(logo, Rect2i(Vector2i.ZERO, logo.get_size()), dst)
	splash.convert(Image.FORMAT_RGB8)
	if splash.save_png(base + "splash.png"):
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
