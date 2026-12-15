extends SceneTree


func _initialize():
	var file := FileAccess.open("res://dist/windows/第三方许可.txt", FileAccess.WRITE)
	file.store_line(Engine.get_license_text())
	for component in Engine.get_copyright_info():
		file.store_line("\n" + component.name)
		for part in component.parts:
			for line in part.copyright:
				file.store_line("Copyright " + line)
			file.store_line(part.license)
	var licenses := Engine.get_license_info()
	for license in licenses:
		file.store_line("\n" + license + "\n" + licenses[license])
	file.close()
	quit()
