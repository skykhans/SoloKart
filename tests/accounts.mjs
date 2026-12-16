import { spawn } from 'node:child_process'
import { once } from 'node:events'
import { mkdtempSync, rmSync } from 'node:fs'
import { createServer } from 'node:http'
import { resolve } from 'node:path'

const dir = mkdtempSync(resolve('.godot/cloud-'))
process.env.SOLOKART_ACCOUNTS = dir
const { handleAccount } = await import('../tools/accounts.mjs')
const site = createServer(handleAccount)
try {
  site.listen(0, '127.0.0.1')
  await once(site, 'listening')
  const child = spawn(process.argv[2], ['--headless', '--log-file', resolve(dir, 'test.log'),
    '--script', 'tests/accounts.gd', '--quit-after', '1200', '--', String(site.address().port)],
    { windowsHide: true, timeout: 30000, stdio: ['ignore', 'pipe', 'pipe'] })
  let output = ''
  for (const stream of [child.stdout, child.stderr]) stream.on('data', chunk => { output += chunk })
  const [code] = await once(child, 'close')
  console.log(output)
  if (code !== 0 || !output.includes('ACCOUNTS PASS') || output.includes('SCRIPT ERROR')) process.exitCode = 1
} finally {
  site.close()
  rmSync(dir, { recursive: true })
}
