extends RefCounted

const Replay = preload("res://src/race/replay.gd")
const Room = preload("res://src/net/room.gd")
var files := PackedStringArray()
var index := 0
var folder := ""


func directory(game) -> String:
	return game.profile.path.get_base_dir().path_join("replays").path_join(
		game.account.endpoint.sha256_text().left(10) + "_" + game.account.identity + "_" + game.Motor.PHYSICS_VERSION
	)


func refresh(game):
	folder = directory(game)
	files.clear()
	if DirAccess.dir_exists_absolute(folder):
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(".skr"):
				files.append(file)
	files.reverse()
	index = mini(index, maxi(0, files.size() - 1))


func checksum(bytes: PackedByteArray) -> PackedByteArray:
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(bytes)
	return hash.finish()


func save(game, client) -> bool:
	var path := directory(game)
	if DirAccess.make_dir_recursive_absolute(path) != OK:
		return false
	var replay = client.race.replay
	var data := {
		"route": client.route, "mode": client.rules.mode, "laps": client.rules.laps,
		"slot": client.slot, "labels": client.labels, "outfits": client.outfits,
		"flames": client.flames, "times": replay.times, "frames": replay.frames
	}
	var stamp := Time.get_datetime_string_from_system(false, true).replace(":", "-")
	var name := "%s  %s  %s  %d.skr" % [
		stamp, game.Circuit.NAMES[client.route], game.Session.MODES[client.rules.mode], client.serial
	]
	var bytes := var_to_bytes(data)
	var payload := "SKR1".to_ascii_buffer() + checksum(bytes) + bytes
	replay.saved = game.profile.replace_file(path.path_join(name), payload)
	index = 0
	return replay.saved


func play(game) -> bool:
	var bytes := FileAccess.get_file_as_bytes(folder.path_join(files[index]))
	if bytes.size() <= 36 or bytes.slice(0, 4).get_string_from_ascii() != "SKR1":
		return false
	var payload := bytes.slice(36)
	if checksum(payload) != bytes.slice(4, 36):
		return false
	var data = bytes_to_var(payload)
	if data is not Dictionary or data.get("route", -1) not in range(game.Circuit.NAMES.size()):
		return false
	var track = game.get_track(data.route)
	var race := Room.create_race(track, data.mode, data.laps, data.labels.size())
	var replay := Replay.new()
	replay.times = data.times
	replay.frames.assign(data.frames)
	replay.labels = data.labels
	replay.seek(0)
	race.replay = replay
	game.load_course(data.route)
	game.world.prepare_grid(race, data.outfits, false, data.labels, data.slot, data.flames)
	game.race = race
	game.watch = data.slot
	game.cam_angle = replay.frames[0].poses[data.slot].w
	game.open("replay")
	return true


func erase() -> Error:
	return DirAccess.remove_absolute(folder.path_join(files[index]))
