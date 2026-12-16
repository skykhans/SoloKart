extends RefCounted

const Motor = preload("res://src/kart/motor.gd")
const TIERS := ["青铜", "白银", "黄金", "钻石", "大师"]
var players := {}
var season := ""
var path: String
var history := {}
var records := {}
const PAGE_SIZE := 8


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
		records = cfg.get_value("league", "records", {})
	rollover(Time.get_date_string_from_system(true).left(7))


func save():
	if path.is_empty():
		return
	var cfg := ConfigFile.new()
	cfg.set_value("league", "players", players)
	cfg.set_value("league", "season", season)
	cfg.set_value("league", "history", history)
	cfg.set_value("league", "records", records)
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
		"points": 1000, "games": 0, "stars": 0, "friends": [], "requests": [],
		"team": "", "invites": [], "blocked": [], "reports": 0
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


func standings(id: String, route: int, previous: int, page: int) -> Dictionary:
	var rows := []
	var month := season
	var seasons := history.keys()
	seasons.sort()
	if route >= 0:
		var times: Dictionary = records.get(Motor.PHYSICS_VERSION, {}).get(route, {})
		for driver in times:
			rows.append([driver, times[driver]])
		rows.sort_custom(func(a, b): return a[1] < b[1] if a[1] != b[1] else a[0] < b[0])
	elif previous > 0:
		month = seasons[-previous]
		rows = history[month]
	else:
		rows = board()
	var pages := maxi(1, ceili(float(rows.size()) / PAGE_SIZE))
	page = clampi(page, 0, pages - 1)
	var start := page * PAGE_SIZE
	var entries := []
	var personal := []
	var place := 0
	for i in rows.size():
		var row: Array = rows[i]
		if i == 0 or rows[i - 1][1] != row[1]:
			place = i + 1
		if row[0] == id:
			personal = [place, row[1]]
		if i >= start and i < start + PAGE_SIZE:
			entries.append([place] + row)
	return {
		"season": month,
		"previous": previous,
		"archives": seasons.size(),
		"route": route,
		"page": page,
		"pages": pages,
		"entries": entries,
		"personal": personal
	}


func settle(order: Array, route: int):
	var current: Dictionary = records.get_or_add(Motor.PHYSICS_VERSION, {})
	var times: Dictionary = current.get_or_add(route, {})
	for entry in order:
		if entry[1] > 0:
			var ms := int(entry[1] * 1000)
			if not times.has(entry[0]) or ms < times[entry[0]]:
				times[entry[0]] = ms
	var winner: String = order[0][0]
	var loser: String = order[1][0]
	var a = players[winner]
	var b = players[loser]
	var delta := roundi(32.0 / (1 + pow(10, (a.points - b.points) / 400.0)))
	a.points += delta
	b.points -= delta
	a.games += 1
	b.games += 1
	save()
	return delta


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
					var p_blocked: Array = p.get("blocked", [])
					var q_blocked: Array = q.get("blocked", [])
					if id in q_blocked or target in p_blocked:
						return "已屏蔽对方，无法发送好友申请"
					if target in p.requests:
						p.requests.erase(target)
						p.friends.append(target)
						q.friends.append(id)
					elif id not in q.requests and target not in p.friends:
						q.requests.append(id)
				"block":
					if not p.has("blocked"):
						p["blocked"] = []
					if target in p.blocked:
						p.blocked.erase(target)
					else:
						p.blocked.append(target)
						p.friends.erase(target)
						q.friends.erase(id)
						p.requests.erase(target)
						q.requests.erase(id)
						p.invites.erase(target)
				"report":
					q["reports"] = q.get("reports", 0) + 1
					save()
					return "已提交举报记录"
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
	return {
		"id": id,
		"recent": p.get("recent", []),
		"season": season,
		"rank": rank_name(p),
		"points": p.points,
		"stars": p.stars,
		"friends": p.friends,
		"requests": p.requests,
		"team": p.team,
		"roster": roster,
		"invites": p.invites,
		"blocked": p.get("blocked", [])
	}
