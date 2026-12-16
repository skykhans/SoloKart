import { createHash, randomBytes, scrypt, timingSafeEqual } from 'node:crypto'
import { mkdirSync, readFileSync, renameSync, writeFileSync } from 'node:fs'
import { createServer } from 'node:http'
import { join, resolve } from 'node:path'
import { homedir } from 'node:os'
import { pathToFileURL } from 'node:url'
import { promisify } from 'node:util'

const directory = resolve(process.env.SOLOKART_ACCOUNTS || join(homedir(), '.solokart', 'accounts'))
const derive = promisify(scrypt)
const hash = text => createHash('sha256').update(text).digest('hex')
const random = bytes => randomBytes(bytes).toString('hex')
const same = (a, b) => timingSafeEqual(Buffer.from(a, 'hex'), Buffer.from(b, 'hex'))
const busy = new Set()
const attempts = new Map()

function check(ok, status, error) {
  if (!ok) throw Object.assign(new Error(error), { status })
}

function initialSave() {
  return { version: 1, times: {}, splits: {}, profile: {
    nickname: '无名车手', avatar: 6, flame: 0, onboarded: false, driver: 0, helmet: 0, paint: 0, model: 0,
    xp: 0, coins: 0, owned: [0, 1, 2, 3], owned_drivers: [0, 1, 4], owned_helmets: [0],
    medals: [], lessons: [], licenses: [0, 0, 0], exam_times: [0, 0, 0], career: 0, cup: {}, cups: 0,
    quest_day: '', quest_prog: [0, 0, 0], quest_claimed: [], starts: 0, finishes: 0, wins: 0, drifts: 0, sprays: 0
  } }
}

function validate(data) {
  const p = data?.profile
  const int = n => Number.isSafeInteger(n) && n >= 0
  const time = n => Number.isFinite(n) && n >= 0
  const obj = v => v && typeof v === 'object' && !Array.isArray(v)
  const list = (v, size, fn) => Array.isArray(v) && v.length === size && v.every(fn)
  const collection = (v, limit) => Array.isArray(v) && new Set(v).size === v.length && v.every(n => int(n) && n < limit)
  const records = (v, fn) => obj(v) && Object.entries(v).every(([k, val]) => /^[a-z0-9_]+$/i.test(k) && fn(val))
  check(data?.version === 1 && obj(p) &&
    ['xp', 'coins', 'model', 'driver', 'helmet', 'paint', 'career', 'cups', 'starts', 'finishes', 'wins',
      'drifts', 'sprays', 'avatar', 'flame'].every(k => int(p[k])) &&
    p.model < 3 && p.avatar >= 1 && p.avatar <= 9 && p.flame < 3 && p.career <= 3 &&
    typeof p.onboarded === 'boolean' && typeof p.nickname === 'string' && [...p.nickname].length <= 24 && typeof p.quest_day === 'string' &&
    collection(p.owned, 8) && p.owned.includes(p.paint) && collection(p.owned_drivers, 5) && p.owned_drivers.includes(p.driver) &&
    collection(p.owned_helmets, 2) && p.owned_helmets.includes(p.helmet) &&
    collection(p.medals, 5) && collection(p.lessons, 7) && collection(p.quest_claimed, 3) &&
    list(p.licenses, 3, n => int(n) && n < 4) && list(p.exam_times, 3, time) && list(p.quest_prog, 3, int) &&
    obj(p.cup) && (!Object.keys(p.cup).length || ([1, 2].includes(p.cup.route) && int(p.cup.model) &&
      p.cup.model < 3 && int(p.cup.level) && p.cup.level < 3 && int(p.cup.laps) && p.cup.laps >= 1 &&
      p.cup.laps <= 5 && list(p.cup.scores, 8, int))) &&
    records(data.times, time) && records(data.splits, v => Array.isArray(v) && v.every(time)), 400, '存档格式错误')
  return data
}

async function transact(id, body) {
  const path = join(directory, id + '.json')
  let account
  try { account = JSON.parse(readFileSync(path, 'utf8')) }
  catch (e) { if (e.code !== 'ENOENT') throw e }
  const { action, password, token } = body
  const reply = {}
  if (['save', 'logout', 'check'].includes(action)) {
    check(account?.expires > Date.now() && typeof token === 'string' && same(account.session, hash(token)), 401, '登录已失效，请重新登录')
    if (action === 'check') {
      check(body.revision === account.revision, 409, '云端进度已更新，请重新登录')
      return { revision: account.revision }
    } else if (action === 'save') {
      check(body.revision === account.revision, 409, '云端进度已更新，请重新登录')
      account.data = validate(body.data)
      reply.revision = ++account.revision
    } else {
      account.expires = 0
      delete account.session
    }
  } else {
    check(['login', 'register', 'recover'].includes(action), 400, '未知请求')
    check(typeof password === 'string' && password.length >= 8 && password.length <= 128, 400, '密码需为 8 至 128 位')
    if (action === 'register') {
      check(!account, 409, '账号已注册')
      account = { data: initialSave(), revision: 1 }
    }
    if (action === 'recover') {
      check(account && typeof body.code === 'string' && same(account.recovery, hash(body.code)), 401, '账号或恢复码错误')
    }
    const salt = action === 'login' && account ? account.salt : random(16)
    const key = await derive(password, salt, 32, { N: 65536, r: 8, p: 2, maxmem: 96 * 1024 * 1024 })
    if (action === 'login') {
      check(account && same(account.password, key.toString('hex')), 401, '账号或密码错误')
    } else {
      account.salt = salt
      account.password = key.toString('hex')
      reply.code = random(16)
      account.recovery = hash(reply.code)
    }
    reply.token = random(32)
    account.session = hash(reply.token)
    account.expires = Date.now() + 86400000
    Object.assign(reply, { id, data: account.data, revision: account.revision })
  }
  mkdirSync(directory, { recursive: true, mode: 0o700 })
  writeFileSync(path + '.tmp', JSON.stringify(account), { mode: 0o600 })
  renameSync(path + '.tmp', path)
  return reply
}

export async function handleAccount(req, res) {
  res.setHeader('Content-Type', 'application/json; charset=utf-8')
  res.setHeader('Cache-Control', 'no-store')
  try {
    check(req.url === '/api/account' && req.method === 'POST' && req.headers['content-type']?.split(';')[0] === 'application/json', 400, '请求格式错误')
    const chunks = []
    let length = 0
    for await (const chunk of req) {
      length += chunk.length
      check(length <= 262144, 413, '云存档超过 256 KB')
      chunks.push(chunk)
    }
    let body
    try { body = JSON.parse(Buffer.concat(chunks)) } catch { check(false, 400, '请求格式错误') }
    check(typeof body?.name === 'string' && /^[a-z0-9_]{3,24}$/i.test(body.name), 400, '账号为 3 至 24 位字母、数字或下划线')
    const id = 'u' + hash(body.name.toLowerCase()).slice(0, 16)
    if (['register', 'login', 'recover'].includes(body.action)) {
      const now = Date.now()
      for (const [key, value] of attempts) if (value.until <= now) attempts.delete(key)
      const rate = attempts.get(id) || { count: 0, until: now + 60000 }
      check(++rate.count <= 10 && attempts.size < 2048, 429, '操作频繁，请稍后再试')
      attempts.set(id, rate)
    }
    check(!busy.has(id) && busy.size < 4, 429, '服务繁忙，请稍后再试')
    busy.add(id)
    try { res.end(JSON.stringify(await transact(id, body))) }
    finally { busy.delete(id) }
  } catch (e) {
    res.writeHead(e.status || 500).end(JSON.stringify({ error: e.status ? e.message : '账号服务暂时不可用' }))
  }
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  createServer(handleAccount).listen(29474, '127.0.0.1', () => console.log('SoloKart accounts ready on 127.0.0.1:29474'))
}
