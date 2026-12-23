extends SceneTree

const Profile = preload("res://src/data/profile.gd")
var path := "res://.godot/profile_%d.cfg" % OS.get_process_id()


func read_profile():
	var profile := Profile.new()
	profile.path = path
	profile.load_data()
	return profile


func _initialize():
	var p = read_profile()
	assert(not p.read_only and p.error.is_empty())
	p.save()
	assert(FileAccess.file_exists(path))
	var legacy := ConfigFile.new()
	legacy.set_value("profile", "coins", 200)
	legacy.set_value("profile", "owned_drivers", [0, 1, 3])
	legacy.set_value("profile", "licenses", [1, 2, 3])
	legacy.set_value("profile", "career", 2)
	legacy.set_value(
		"profile", "cup", {"route": 1, "model": 1, "level": 2, "laps": 3, "scores": [8, 6, 5, 4, 3, 2, 1, 0]}
	)
	assert(legacy.save(path) == OK)
	p = read_profile()
	assert(p.data.coins == 200 and p.data.career == 2)
	assert(p.data.owned_drivers == [0, 1, 3, 4])
	var old_key := p.key().replace(Profile.Motor.PHYSICS_VERSION, "physics5")
	p.cfg.set_value("times", old_key, 98.0)
	assert(p.best() == 0 and not old_key in p.ghost_path())
	p.data.driver = 4
	p.data.coins -= Profile.PRICES[4]
	p.data.owned.append(4)
	p.data.paint = 4
	for route in Profile.Circuit.NAMES.size():
		p.cfg.set_value("times", p.key(route), 120.5 + route)
	p.save()
	assert(p.error.is_empty() and not FileAccess.file_exists(path + ".tmp"))
	p = read_profile()
	assert(p.cfg.get_value("meta", "version") == Profile.VERSION)
	assert(p.cloud_data().times[old_key] == 98.0 and p.best() == 120.5)
	p.cfg.set_value("meta", "version", 4)
	for key in ["angle_hud", "streak_hud"]:
		p.cfg.erase_section_key("profile", key)
	assert(p.cfg.save(path) == OK)
	p = read_profile()
	assert(not p.read_only and not p.data.angle_hud and not p.data.streak_hud)
	p.data.angle_hud = true
	p.data.streak_hud = true
	p.save()
	p = read_profile()
	assert(p.data.angle_hud and p.data.streak_hud)
	p.cfg.set_value("meta", "version", 3)
	p.cfg.erase_section_key("profile", "deadzone")
	assert(p.cfg.save(path) == OK)
	p = read_profile()
	assert(not p.read_only and p.data.deadzone == 16)
	assert(p.data.coins == 80 and p.data.paint == 4 and 4 in p.data.owned)
	assert(p.data.driver == 4 and p.data.owned_drivers == [0, 1, 3, 4])
	assert(p.data.cup.scores[0] == 8 and p.data.licenses == [1, 2, 3])
	for route in Profile.Circuit.NAMES.size():
		assert(p.best(route) == 120.5 + route and p.data.route == 0)
	for field in ["laps", "model", "auto", "reverse"]:
		var old = p.data[field]
		p.data[field] = true if field in ["auto", "reverse"] else 1
		assert(p.best() == 0)
		p.data[field] = old
	var file := FileAccess.open(p.ghost_path(), FileAccess.WRITE)
	file.store_var("invalid")
	file.close()
	assert(p.ghost().is_empty())
	DirAccess.remove_absolute(p.ghost_path())
	for bad in [
		{"route": Profile.Circuit.NAMES.size()},
		{"bindings": []},
		{"pad_bindings": [-1, -1, -1, -1, 0, 10, 10, 2, 3, 999]},
		{"cup": {"route": 1}},
		{"tune": [1, 1, 1, 1, NAN]},
		{"owned": [9]},
		{"driver": 2},
		{"driver": Profile.DRIVERS.size()},
		{"version": Profile.VERSION + 1}
	]:
		var broken := ConfigFile.new()
		for k in bad:
			broken.set_value("meta" if k == "version" else "profile", k, bad[k])
		assert(broken.save(path) == OK)
		var before := FileAccess.get_sha256(path)
		p = read_profile()
		assert(p.read_only and not p.error.is_empty())
		p.award(100, 100)
		assert(FileAccess.get_sha256(path) == before)
	DirAccess.remove_absolute(path)
	p = read_profile()
	p.path = path + "/missing.cfg"
	p.save()
	assert(not p.error.is_empty() and not FileAccess.file_exists(p.path + ".tmp"))
	print("PROFILE PASS")
	quit()
