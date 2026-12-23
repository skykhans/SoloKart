extends RefCounted

const LESSONS := [
	"起步加速",
	"转弯与刹车",
	"入弯漂移",
	"出弯小喷",
	"集气与氮气",
	"道具防守",
	"完整试跑",
	"风车谷 B 证",
	"落霞湾 A 证",
	"极光岭 S 证",
	"新秀冲刺",
	"湾区道具战",
	"雪岭决战"
]
const EXAM := 7
const CAREER := 10
const LIMITS := [[60, 43, 33], [75, 55, 41], [68, 48, 37]]
const GRADES := ["未达标", "铜牌", "银牌", "金牌"]
enum Drill { FREE, DOUBLE, CHAIN, JUMP, DRAG }
const DRILLS := ["自由驾驶", "断位双喷", "连续漂移喷", "空喷接落地喷", "稳态拖漂喷"]
var index: int
var route: int
var stage := 0
var grade := 0
var feedback := ""


static func coach(drill: int, m, controls) -> String:
	if drill == Drill.DRAG:
		if m.mini_window:
			if m.cut:
				return "已反打回正，拖漂时只需松开方向"
			return "松开再按油门，触发拖漂喷" if m.drag_hold >= m.DRAG_TIME else "过早松开，重新起漂"
		if m.drift:
			return "松开漂移键，准备喷射" if m.drag_hold >= m.DRAG_TIME else "方向回中，保持油门和漂移键"
		if m.speed < 24:
			return "加速至 87 km/h 以上"
	if drill == Drill.JUMP:
		if m.airborne:
			return "松开再按油门，完成空喷" if m.mini_window else "等车轮触地，再松按油门"
		return "立即松按油门，完成落地喷" if m.landing else "保持直线，加速驶上跳台"
	if m.follow_up:
		return "松开油门，准备第二喷" if m.follow_up > m.DOUBLE_WINDOW else "现在按油门，完成双喷"
	if m.mini_window:
		return "松开再按油门，触发小喷"
	if m.drift:
		if m.drift_age < 0.23:
			return "保持漂移，满 0.23 秒后出弯"
		return "反打方向至车头回正" if drill == Drill.DOUBLE else "松开漂移键，准备小喷"
	if m.mini and drill == Drill.CHAIN:
		return "在喷射结束前再次按方向和漂移键"
	if m.speed <= 13:
		return "加速至 47 km/h 以上"
	return "按方向和 %s 起漂" % controls.label(4)


func _init(id: int):
	index = id
	route = (id - CAREER) if id >= CAREER else maxi(0, id - EXAM)


func prepare(race):
	if index == 5:
		race.drivers[0].inventory = [0, 1]
	if index >= EXAM and index < CAREER:
		race.deadline = LIMITS[route][0]


func hint(controls) -> String:
	match index:
		0:
			return "倒计时最后 0.32 秒按住 %s，触发起步加速" % controls.label(0)
		1:
			return ["加速到 72 km/h", "按 %s 刹车减速到 54 km/h 以下" % controls.label(1), "松开刹车，加油并转向"][stage]
		2:
			return "超过 47 km/h，按方向和 %s 漂移 0.3 秒" % controls.label(4)
		3:
			return "漂移 0.3 秒后反打或松 %s，再松开并重按油门" % controls.label(4)
		4:
			return "多次漂移集满一罐氮气" if stage == 0 else "按 %s 使用氮气" % controls.label(5)
		5:
			return (
				"按 %s 切到护盾，泡泡将在发车 4 秒后命中" % controls.label(7)
				if stage == 0
				else ("护盾已开启，等待拦截" if stage == 2 else "按 %s 开盾挡住泡泡" % controls.label(6))
			)
		6:
			return "依次通过三座拱门，完成一圈"
	if index >= CAREER:
		return ["新秀竞速一圈，进入前三", "进阶道具两圈，进入前二", "专家竞速三圈，夺得冠军"][route]
	var limits: Array = LIMITS[route]
	return "单圈目标    铜 %d 秒    银 %d 秒    金 %d 秒" % limits


func update(race, brake: bool):
	var d = race.drivers[0]
	var m = d.car
	var passed := false
	match index:
		0:
			passed = m.mini > 0
			if not passed:
				feedback = "错过起步窗口，等倒计时 1 即将结束再按油门"
		1:
			if stage == 0 and m.speed >= 20:
				stage = 1
			elif stage == 1 and brake and m.speed > 0 and m.speed <= 15:
				stage = 2
			passed = stage == 2 and absf(m.steer) > 0.5 and m.speed > 5 and not brake
		2:
			passed = m.drift != 0 and m.drift_age >= 0.3
		3:
			passed = race.minis > 0
		4:
			if m.tanks:
				stage = 1
			passed = m.nitro > 0
		5:
			stage = 2 if d.shield > 0 else int(d.inventory and d.inventory.front() == 1)
			if race.elapsed >= 4:
				passed = d.shield > 0
				d.hit(1.45)
				if not passed:
					feedback = "泡泡命中，先换到护盾再使用"
		6:
			passed = d.finish > 0
		_:
			if index >= CAREER:
				if not race.done:
					return
				var place: int = race.order.find(d) + 1
				grade = int(d.finish > 0 and place <= 3 - route)
				feedback = (
					("第 %d 名" % place if d.finish else "未完赛") + ("   ·   晋级" if grade else "   ·   未达目标")
				)
				return
			for limit in LIMITS[route]:
				if d.finish > 0 and d.finish <= limit:
					grade += 1
			passed = grade > 0
	if passed:
		if index < EXAM:
			grade = 1
		feedback = "课程通过" if index < EXAM else GRADES[grade]
	elif race.done:
		feedback = "超时或目标未完成"
	race.done = not feedback.is_empty()
