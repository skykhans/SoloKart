extends RefCounted
const Motor = preload("res://src/kart/motor.gd")
const PAINTS := ["朱红", "海蓝", "橙光", "薄荷", "星紫", "桃粉", "闪金", "石墨"]
const LEVELS := ["新秀", "进阶", "专家"]
const PRICES := [0, 0, 0, 0, 120, 160, 220, 260]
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
	"fps": 0,
	"vsync": true,
	"resolution": 0,
	"bindings": preload("res://src/app/controls.gd").DEFAULTS.duplicate(),
	"sensitivity": 10,
	"rumble": true,
	"fullscreen": false,
	"tune": Motor.DEFAULTS.duplicate(),
	"mute": false,
	"cup": {},
	"medals": [],
	"cups": 0,
	"fx": true
}
var failed := false
var last_reward := 0
var last_xp := 0
var new_best := false
var cup_totals := []
var path := "user://practice.cfg"


func load_data():
	var source := path
	if path == "user://practice.cfg" and not FileAccess.file_exists(path):
		source = OS.get_user_data_dir().get_base_dir().path_join("SoloCar/practice.cfg")
	if cfg.load(source) != OK:
		return
	for k in data:
		data[k] = cfg.get_value("profile", k, data[k])
	if not cfg.has_section("profile"):
		for k in ["tune", "mute"]:
			data[k] = cfg.get_value("drive", k, data[k])
		if cfg.has_section_key("record", "best"):
			cfg.set_value("times", "0_3_0", cfg.get_value("record", "best"))


func save():
	for k in data:
		cfg.set_value("profile", k, data[k])
	failed = cfg.save(path) != OK


func key() -> String:
	var parts := PackedStringArray(
		["physics2", str(data.route), str(data.laps), str(data.model), str(int(data.auto))]
	)
	for value in data.tune:
		parts.append(str(roundi(value * 100)))
	return "_".join(parts)


func best() -> float:
	return cfg.get_value("times", key(), 0.0)


func ghost_path() -> String:
	return path.get_basename() + "_" + key() + ".ghost"


func ghost() -> PackedVector4Array:
	if not data.ghost or not FileAccess.file_exists(ghost_path()):
		return PackedVector4Array()
	var file := FileAccess.open(ghost_path(), FileAccess.READ)
	return file.get_var()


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


func record(race):
	var me = race.drivers[0]
	new_best = false
	last_reward = 0
	cup_totals.clear()
	if race.mode == race.CUP:
		cup_totals = data.cup.get("scores", [0, 0, 0, 0, 0, 0, 0, 0]).duplicate()
		for i in race.order.size():
			if race.order[i].finish:
				cup_totals[race.order[i].id] += race.SCORE[i]
		if data.route == 2:
			if cup_totals[0] > 0 and cup_totals[0] == cup_totals.max():
				data.cups += 1
				last_reward += 150
			data.cup = {}
		else:
			data.cup = {
				"route": data.route + 1,
				"scores": cup_totals.duplicate(),
				"laps": data.laps,
				"level": data.level,
				"model": data.model
			}
	if me.finish and (race.mode != race.TRIAL or race.ranked):
		data.finishes += 1
		data.drifts += race.drift_count
		data.sprays += race.minis
		if race.mode == race.TRIAL:
			if race.ranked and (best() == 0 or me.finish < best()):
				new_best = true
				cfg.set_value("times", key(), me.finish)
				cfg.set_value("splits", key(), me.splits.duplicate())
				var file := FileAccess.open(ghost_path(), FileAccess.WRITE)
				if file:
					file.store_var(race.samples)
		else:
			last_reward += 10 * race.goal
			if race.winner() == 0:
				data.wins += 1
				last_reward += 30
		var achieved := [true, data.sprays >= 5, data.wins >= 1, data.drifts >= 50, data.cups > 0]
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
	award(xp, last_reward)
