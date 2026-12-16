import { spawn } from 'node:child_process'
import { once } from 'node:events'
import { createServer } from 'node:http'
import { homedir } from 'node:os'
import { join } from 'node:path'

process.env.SOLOKART_ACCOUNTS = join(homedir(), '.solokart', 'demo')
const { handleAccount } = await import('./accounts.mjs')
const site = createServer(handleAccount)
const password = 'SoloKart123'
try {
  site.listen(29475, '127.0.0.1')
  await once(site, 'listening')
  const response = await fetch('http://127.0.0.1:29475/api/account', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ action: 'register', name: 'demo', password })
  })
  if (!response.ok && response.status !== 409) throw new Error((await response.json()).error)
  const game = spawn('dist/windows/SoloKart.exe', process.argv.slice(2), {
    stdio: 'inherit',
    env: { ...process.env, SOLOKART_DEMO_PASSWORD: password }
  })
  const [code] = await once(game, 'close')
  process.exitCode = code
} finally {
  site.close()
}
