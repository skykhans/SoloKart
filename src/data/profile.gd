extends RefCounted
const Motor = preload("res://src/kart/motor.gd")
const MODELS := ["疾风 · 均衡", "烈焰 · 加速", "锋翼 · 转向"]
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
	"owned": [0, 1, 2, 3],
	"starts": 0,
	"finishes": 0,
	"wins": 0,
	"drifts": 0,
	"sprays": 0,
	"ghost": true,
	"auto": false,
	"volume": 7,
	"shadows": true,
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
	return "%d_%d_%d" % [data.route, data.laps, data.model]


func best() -> float:
	return cfg.get_value("times", key(), 0.0)


func ghost_path() -> String:
	return path.get_basename() + "_" + key() + ".ghost"


func ghost() -> PackedVector3Array:
	if not data.ghost or not FileAccess.file_exists(ghost_path()):
		return PackedVector3Array()
	var file := FileAccess.open(ghost_path(), FileAccess.READ)
	return file.get_var()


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
	if me.finish:
		data.finishes += 1
		data.drifts += race.drift_count
		data.sprays += race.minis
		if race.mode == race.TRIAL:
			if best() == 0 or me.finish < best():
				new_best = true
				cfg.set_value("times", key(), me.finish)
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
	data.coins += last_reward
	save()
