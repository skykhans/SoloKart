extends RefCounted
signal saved

const CLOUD_FIELDS := [
	"nickname", "avatar", "flame", "onboarded", "model", "paint", "helmet", "driver", "coins", "xp", "owned", "owned_drivers",
	"owned_helmets", "medals", "lessons", "licenses", "exam_times", "career", "cup", "cups",
	"quest_day", "quest_prog", "quest_claimed", "starts", "finishes", "wins", "drifts", "sprays"
]
const Circuit = preload("res://src/track/circuit.gd")
const Controls = preload("res://src/app/controls.gd")
const Motor = preload("res://src/kart/motor.gd")
const PAINTS := ["青玉", "靛蓝", "琥珀", "朱砂", "绛紫", "桃夭", "鎏金", "玄墨"]
const DRIVERS := ["凌云", "沧澜", "赤羽", "霜华", "青萝"]
const LEVELS := ["新秀", "进阶", "专家"]
const PRICES := [0, 0, 0, 0, 120, 160, 220, 260]
const DRIVER_PRICES := [0, 0, 140, 200, 0]
static var free_drivers := range(DRIVERS.size()).filter(func(i): return DRIVER_PRICES[i] == 0)
const HELMET_PRICES := [0, 150]
const QUESTS := [
	{"title": "完成 2 场对战", "goal": 2, "reward": 60},
	{"title": "累计漂移 15 次", "goal": 15, "reward": 50},
	{"title": "触发小喷 6 次", "goal": 6, "reward": 50}
]
var cfg := ConfigFile.new()
var data := {
	"mode": 0,
	"route": 0,
	"laps": 3,
	"level": 0,
	"count": 8,
	"model": 0,
	"paint": 0,
	"helmet": 0,
	"coins": 0,
	"xp": 0,
	"lessons": [],
	"licenses": [0, 0, 0],
	"exam_times": [0.0, 0.0, 0.0],
	"owned": [0, 1, 2, 3],
	"owned_drivers": free_drivers.duplicate(),
	"owned_helmets": [0],
	"quest_day": "",
	"quest_prog": [0, 0, 0],
	"quest_claimed": [],
	"starts": 0,
	"finishes": 0,
	"wins": 0,
	"drifts": 0,
	"sprays": 0,
	"ghost": true,
	"auto": false,
	"volume": 7,
	"music": 5,
	"career": 0,
	"shadows": true,
	"quality": 1,
	"fps": 3,
	"vsync": true,
	"resolution": 0,
	"bindings": Controls.DEFAULTS.duplicate(),
	"pad_bindings": Controls.PAD.duplicate(),
	"sensitivity": 10,
	"deadzone": 16,
	"rumble": true,
	"colorblind": false,
	"angle_hud": false,
	"streak_hud": false,
	"cam_shake": true,
	"ui_scale": 10,
	"fullscreen": false,
	"tune": Motor.DEFAULTS.duplicate(),
	"mute": false,
	"cup": {},
	"medals": [],
	"cups": 0,
	"fx": true,
	"reverse": false,
	"driver": 0,
	"nickname": "无名车手",
	"avatar": 6,
	"flame": 0,
	"onboarded": false
}
const VERSION := 5
const FLAMES := ["青焰", "金焰", "紫焰"]
static var LIMITS := {
	"avatar": [1, 9],
	"flame": [0, 2],
	"mode": [0, 5],
	"route": [0, Circuit.NAMES.size() - 1],
	"laps": [1, 5],
	"level": [0, 2],
	"count": [2, 8],
	"model": [0, 2],
	"paint": [0, 7],
	"helmet": [0, 1],
	"volume": [0, 10],
	"music": [0, 10],
	"career": [0, 3],
	"quality": [0, 3],
	"fps": [0, 4],
	"resolution": [0, 3],
	"sensitivity": [5, 15],
	"deadzone": [0, 30],
	"ui_scale": [8, 12],
	"driver": [0, DRIVERS.size() - 1]
}
var error := ""
var read_only := false
var last_reward := 0
var last_xp := 0
var new_best := false
var cup_table := []
var cup_player := {}
var path := "user://practice.cfg"


func load_data():
	var source := path
	if path == "user://practice.cfg" and not FileAccess.file_exists(path):
		source = OS.get_user_data_dir().get_base_dir().path_join("SoloCar/practice.cfg")
	if not FileAccess.file_exists(source):
		return
	var loaded := ConfigFile.new()
	read_only = true
	error = "存档读取失败，本次进度不会保存"
	if loaded.load(source) != OK:
		return
	var version = loaded.get_value("meta", "version", 0)
	if version is not int or version < 0 or version > VERSION:
		error = "存档版本不兼容，本次进度不会保存"
		return
	error = "存档数据异常，本次进度不会保存"
	var candidate := data.duplicate(true)
	if loaded.has_section("profile"):
		for k in data:
			var since: int = {"avatar": 3, "flame": 3, "deadzone": 4, "angle_hud": 5, "streak_hud": 5}.get(k, 2)
			if version >= since and not loaded.has_section_key("profile", k):
				return
			candidate[k] = loaded.get_value("profile", k, data[k])
	elif not version and (loaded.has_section("drive") or loaded.has_section("record")):
		for k in ["tune", "mute"]:
			candidate[k] = loaded.get_value("drive", k, data[k])
	else:
		return
	if not valid_profile(candidate):
		return
	for i in free_drivers:
		if i not in candidate.owned_drivers:
			candidate.owned_drivers.append(i)
	for section in ["times", "splits"]:
		if loaded.has_section(section):
			for id in loaded.get_section_keys(section):
				var value = loaded.get_value(section, id)
				if section == "times" and not valid_number(value, 0, INF):
					return
				if (
					section == "splits"
					and (value is not Array or not value.all(func(t): return valid_number(t, 0, INF)))
				):
					return
	cfg = loaded
	data.merge(candidate, true)
	refresh_quests()
	read_only = false
	error = ""


func refresh_quests():
	var today := Time.get_date_string_from_system()
	if data.quest_day != today:
		data.quest_day = today
		data.quest_prog = [0, 0, 0]
		data.quest_claimed = []


func valid_number(value, low, high) -> bool:
	return (value is float or value is int) and is_finite(value) and low <= value and value <= high


func valid_profile(p: Dictionary) -> bool:
	for k in data:
		if typeof(p[k]) != typeof(data[k]):
			return false
		if p[k] is int and p[k] < 0:
			return false
		if k in LIMITS and not valid_number(p[k], LIMITS[k][0], LIMITS[k][1]):
			return false
	if not Controls.valid_pad(p.pad_bindings):
		return false
	for k in ["bindings", "licenses", "exam_times", "tune"]:
		if p[k].size() != data[k].size():
			return false
	var sizes := {
		"lessons": 7, "medals": 5, "owned": 8, "owned_drivers": DRIVERS.size(), "owned_helmets": 2,
		"quest_claimed": 3, "licenses": 4, "bindings": 0x80000000
	}
	for k in sizes:
		var seen := {}
		for v in p[k]:
			if v is not int or v < 0 or v >= sizes[k]:
				return false
			if k != "licenses" and v in seen:
				return false
			seen[v] = true
	if p.paint not in p.owned or p.driver not in p.owned_drivers or p.helmet not in p.owned_helmets:
		return false
	if p.nickname.length() > 24 or 0 in p.bindings or (p.mode in [2, 3] and p.count % 2):
		return false
	if p.quest_prog.size() != QUESTS.size() or not p.quest_prog.all(func(v): return v is int and v >= 0):
		return false
	if not p.tune.all(func(v): return valid_number(v, 0.55, 1.55)):
		return false
	if not p.exam_times.all(func(v): return valid_number(v, 0, INF)):
		return false
	if p.cup:
		for k in ["route", "model", "level", "laps"]:
			if p.cup.get(k) is not int or not valid_number(p.cup[k], LIMITS[k][0], LIMITS[k][1]):
				return false
		if p.cup.get("scores") is not Array or p.cup.scores.size() != 8:
			return false
		return p.cup.route in [1, 2] and p.cup.scores.all(func(v): return v is int and v >= 0)
	return true


func cloud_data() -> Dictionary:
	var values := {}
	for k in CLOUD_FIELDS:
		values[k] = data[k]
	var snapshot := {"version": 1, "profile": values, "times": {}, "splits": {}}
	for section in ["times", "splits"]:
		if cfg.has_section(section):
			for id in cfg.get_section_keys(section):
				snapshot[section][id] = cfg.get_value(section, id)
	return snapshot


# JSON numbers arrive as floats. Only restore integer fields after checking for fractions.
static func restore_numbers(value):
	if value is float and is_finite(value) and floor(value) == value:
		return int(value)
	if value is Array:
		return value.map(restore_numbers)
	if value is Dictionary:
		for k in value:
			value[k] = restore_numbers(value[k])
	return value


func restore_cloud(snapshot: Dictionary) -> bool:
	if snapshot.get("version") != 1 or snapshot.get("profile") is not Dictionary:
		return false
	var candidate := data.duplicate(true)
	for k in CLOUD_FIELDS:
		candidate[k] = restore_numbers(snapshot.profile.get(k))
	if not valid_profile(candidate):
		return false
	var records := ConfigFile.new()
	for section in ["times", "splits"]:
		if snapshot.get(section) is not Dictionary:
			return false
		for id in snapshot[section]:
			if not ("r" + id).is_valid_ascii_identifier():
				return false
			var value = snapshot[section][id]
			if section == "times" and not valid_number(value, 0, INF):
				return false
			if section == "splits" and (value is not Array or not value.all(func(t): return valid_number(t, 0, INF))):
				return false
			records.set_value(section, id, value)
			# The ghost file stays on this device. Keep its link only for the same finish time.
			if section == "times" and cfg.has_section_key("ghost_hash", id):
				if absf(cfg.get_value("times", id, -1.0) - value) < 0.000001:
					records.set_value("ghost_hash", id, cfg.get_value("ghost_hash", id))
	data.merge(candidate, true)
	cfg = records
	refresh_quests()
	return true


func replace_file(target: String, bytes: PackedByteArray) -> bool:
	var temp := target + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if not file:
		return false
	var written := file.store_buffer(bytes)
	file.close()
	if written and FileAccess.get_file_as_bytes(temp) == bytes:
		if DirAccess.rename_absolute(temp, target) == OK:
			return true
	DirAccess.remove_absolute(temp)
	return false


func save(sync_cloud := true):
	if read_only:
		return
	cfg.set_value("meta", "version", VERSION)
	for k in data:
		cfg.set_value("profile", k, data[k])
	error = "" if replace_file(path, cfg.encode_to_text().to_utf8_buffer()) else "存档写入失败，请检查磁盘权限"
	if sync_cloud and not error:
		saved.emit()


func key(route: int = data.route, rev: bool = data.reverse) -> String:
	var parts := PackedStringArray(
		[Motor.PHYSICS_VERSION, str(route), str(data.laps), str(data.model), str(int(data.auto))]
	)
	if rev:
		parts.append("rev")
	for value in data.tune:
		parts.append(str(roundi(value * 100)))
	return "_".join(parts)


func best(route: int = data.route) -> float:
	return cfg.get_value("times", key(route), 0.0)


func ghost_path() -> String:
	return path.get_basename() + "_" + key() + ".ghost"


func ghost() -> PackedVector4Array:
	if read_only or not data.ghost or not FileAccess.file_exists(ghost_path()):
		return PackedVector4Array()
	if FileAccess.get_sha256(ghost_path()) != cfg.get_value("ghost_hash", key(), ""):
		return PackedVector4Array()
	var file := FileAccess.open(ghost_path(), FileAccess.READ)
	if file and file.get_length() >= 4 and file.get_32() == file.get_length() - 4:
		var frames = bytes_to_var(file.get_buffer(file.get_length() - 4))
		if frames is PackedVector4Array:
			for frame in frames:
				if not frame.is_finite():
					return PackedVector4Array()
			return frames
	return PackedVector4Array()


func outfit() -> Vector4i:
	return Vector4i(data.model, data.paint, data.helmet, data.driver)


func rank_level() -> int:
	return 1 + floori(data.xp / 100.0)


func award(xp: int, coins: int):
	last_xp = xp
	last_reward = coins + 25 * floori((data.xp % 100 + xp) / 100.0)
	data.xp += xp
	data.coins += last_reward
	save()


func record_course(course, time: float):
	var xp := 0
	var coins := 0
	if course.index >= course.CAREER:
		if course.grade and data.career == course.route:
			data.career += 1
			xp = 60
			coins = 100
	elif course.index < course.EXAM:
		if course.grade and course.index not in data.lessons:
			data.lessons.append(course.index)
			xp = 15
	else:
		var i: int = course.route
		var gain: int = maxi(0, course.grade - data.licenses[i])
		data.licenses[i] += gain
		if time > 0 and (not data.exam_times[i] or time < data.exam_times[i]):
			data.exam_times[i] = time
		xp = gain * 30
		coins = gain * 40
	award(xp, coins)


func record_cup(race):
	var totals: Array = data.cup.get("scores", [0, 0, 0, 0, 0, 0, 0, 0])
	for i in race.order.size():
		var d = race.order[i]
		var points: int = race.SCORE[i] if d.finish else 0
		totals[d.id] += points
		cup_table.append({"id": d.id, "place": i + 1, "points": points, "total": totals[d.id]})
	cup_table.sort_custom(func(a, b): return a.total > b.total if a.total != b.total else a.id < b.id)
	var scores := cup_table.map(func(row): return row.total)
	for row in cup_table:
		row.rank = scores.find(row.total) + 1 if row.total else 0
		row.tied = scores.count(row.total) > 1
		if row.id == 0:
			cup_player = row
	if data.route == 2:
		if cup_player.rank == 1:
			data.cups += 1
			last_reward += 150
		data.cup = {}
	else:
		data.cup = {
			"route": data.route + 1, "scores": totals, "laps": data.laps, "level": data.level, "model": data.model
		}


func record(race):
	var me = race.drivers[0]
	new_best = false
	last_reward = 0
	cup_table.clear()
	cup_player = {}
	if race.mode == race.CUP:
		record_cup(race)
	var finished: bool = me.finish > 0 and (race.mode != race.TRIAL or race.ranked)
	if finished:
		refresh_quests()
		data.finishes += 1
		data.drifts += race.drift_count
		data.sprays += race.minis
		if race.mode != race.TRIAL and race.mode != race.PRACTICE:
			data.quest_prog[0] = mini(QUESTS[0].goal, data.quest_prog[0] + 1)
		data.quest_prog[1] = mini(QUESTS[1].goal, data.quest_prog[1] + race.drift_count)
		data.quest_prog[2] = mini(QUESTS[2].goal, data.quest_prog[2] + race.minis)
		if race.mode == race.TRIAL:
			if race.ranked and (best() == 0 or me.finish < best()):
				new_best = true
				cfg.set_value("times", key(), me.finish)
				cfg.set_value("splits", key(), me.splits.duplicate())

		else:
			last_reward += 10 * race.goal
			if race.winner() == 0:
				data.wins += 1
				last_reward += 30
	if finished or last_reward > 0:
		var achieved := [data.finishes > 0, data.sprays >= 5, data.wins >= 1, data.drifts >= 50, data.cups > 0]
		for i in achieved.size():
			if achieved[i] and not data.medals.has(i):
				data.medals.append(i)
				last_reward += 40
	var xp := 0
	if me.finish:
		if race.mode == race.TRIAL:
			xp = 10 * race.goal if race.ranked else 0
		else:
			xp = 15 * race.goal + (20 if race.winner() == 0 else 0)
	var bytes := PackedByteArray()
	if new_best and not read_only:
		var frames := var_to_bytes(race.samples)
		bytes.resize(4)
		bytes.encode_u32(0, frames.size())
		bytes.append_array(frames)
		var hash_context := HashingContext.new()
		hash_context.start(HashingContext.HASH_SHA256)
		hash_context.update(bytes)
		cfg.set_value("ghost_hash", key(), hash_context.finish().hex_encode())
	award(xp, last_reward)
	if new_best and error.is_empty() and not replace_file(ghost_path(), bytes):
		error = "成绩已保存，幽灵回放写入失败"


func claim_quests() -> int:
	refresh_quests()
	var total := 0
	for i in QUESTS.size():
		if i not in data.quest_claimed and data.quest_prog[i] >= QUESTS[i].goal:
			data.quest_claimed.append(i)
			total += QUESTS[i].reward
	if total > 0:
		data.coins += total
		save()
	return total
