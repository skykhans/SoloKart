extends RefCounted

const TIERS := ["青铜", "白银", "黄金", "钻石", "大师"]
var players := {}
var season := ""
var path: String
var history := {}


func _init(file: String):
	path = file
	var cfg := ConfigFile.new()
	if file and FileAccess.file_exists(file):
		if cfg.load(file) != OK:
			push_error("League load failed")
			path = ""
			return
		players = cfg.get_value("league", "players")
		season = cfg.get_value("league", "season")
		history = cfg.get_value("league", "history")
	rollover(Time.get_date_string_from_system(true).left(7))


func save():
	if path.is_empty():
		return
	var cfg := ConfigFile.new()
	cfg.set_value("league", "players", players)
	cfg.set_value("league", "season", season)
	cfg.set_value("league", "history", history)
	if cfg.save(path) != OK:
		push_error("League save failed")


func rollover(month: String):
	if month == season:
		return
	if season:
		history[season] = board()
		for p in players.values():
			if p.games >= 3:
				p.stars += 1 + tier(p)
			p.points = 1000
			p.games = 0
	season = month
	if players:
		save()


func register(id: String):
	if players.has(id):
		return
	players[id] = {
		"points": 1000, "games": 0, "stars": 0, "friends": [], "requests": [], "team": "", "invites": []
	}
	save()


func tier(p) -> int:
	return clampi(1 + floori((p.points - 1000) / 100.0), 0, 4)


func rank_name(p) -> String:
	return "定级 %d/3" % p.games if p.games < 3 else TIERS[tier(p)]


func board() -> Array:
	var list := []
	for id in players:
		var p = players[id]
		if p.games:
			list.append([id, p.points, rank_name(p)])
	list.sort_custom(func(a, b): return a[1] > b[1] if a[1] != b[1] else a[0] < b[0])
	return list


func settle(winner: String, loser: String):
	var a = players[winner]
	var b = players[loser]
	var delta := roundi(32.0 / (1 + pow(10, (a.points - b.points) / 400.0)))
	a.points += delta
	b.points -= delta
	a.games += 1
	b.games += 1
	save()


func social(id: String, action: String, target: String) -> String:
	var p = players[id]
	match action:
		"found":
			if p.team:
				return "已加入车队"
			p.team = id
		"leave_team":
			if p.team == id:
				for other in players.values():
					if other.team == id:
						other.team = ""
					other.invites.erase(id)
			p.team = ""
		_:
			if target == id or not players.has(target):
				return "请输入其他车手的 ID"
			var q = players[target]
			match action:
				"friend":
					if target in p.requests:
						p.requests.erase(target)
						p.friends.append(target)
						q.friends.append(id)
					elif id not in q.requests and target not in p.friends:
						q.requests.append(id)
				"remove":
					p.friends.erase(target)
					q.friends.erase(id)
					p.requests.erase(target)
					q.requests.erase(id)
				"invite":
					if p.team != id or q.team or target not in p.friends:
						return "队长可邀请未入队的好友"
					if id not in q.invites:
						q.invites.append(id)
				"accept":
					if p.team or target not in p.invites or q.team != target:
						return "没有可接受的邀请"
					p.team = target
					p.invites.clear()
				"kick":
					if q.team != id:
						return "仅队长可移除队员"
					q.team = ""
	save()
	return "已更新"


func summary(id: String) -> Dictionary:
	var p = players[id]
	var roster := []
	if p.team:
		for key in players:
			if players[key].team == p.team:
				roster.append(key)
	var last: Array = history.values().back() if history else []
	return {
		"id": id,
		"season": season,
		"rank": rank_name(p),
		"points": p.points,
		"stars": p.stars,
		"board": board().slice(0, 5),
		"last": last.slice(0, 3),
		"friends": p.friends,
		"requests": p.requests,
		"team": p.team,
		"roster": roster,
		"invites": p.invites
	}
