import { spawn } from 'node:child_process'
import { createReadStream, statSync } from 'node:fs'
import { createServer } from 'node:http'
import { connect } from 'node:net'
import { extname } from 'node:path'
import { fileURLToPath } from 'node:url'

const dist = new URL('../dist/', import.meta.url)
const origin = 'http://127.0.0.1:8080'
const types = {
  '.html': 'text/html', '.js': 'application/javascript', '.wasm': 'application/wasm',
  '.png': 'image/png', '.pck': 'application/octet-stream', '.txt': 'text/plain'
}
const site = createServer((req, res) => {
  const name = req.url === '/' ? 'index.html' : req.url.slice(1)
  if (!/^(index\.[\w.-]+|licenses\.txt|OFL\.txt)$/.test(name)) return res.writeHead(404).end()
  const file = new URL(`web/${name}`, dist)
  const info = statSync(file, { throwIfNoEntry: false })
  if (!info?.isFile()) return res.writeHead(404).end()
  res.writeHead(200, { 'Content-Type': types[extname(name)], 'Content-Length': info.size })
  createReadStream(file).pipe(res)
})

site.on('upgrade', (req, socket, head) => {
  if (req.url !== '/ws' || (req.headers.origin && req.headers.origin !== origin)) return socket.destroy()
  const game = connect(29473, '127.0.0.1', () => {
    const headers = Object.entries(req.headers).map(([key, value]) => `${key}: ${value}`)
    game.write(['GET /ws HTTP/1.1', ...headers, '', ''].join('\r\n'))
    game.write(head)
    game.pipe(socket).pipe(game)
  })
  game.on('error', () => socket.destroy())
  socket.on('error', () => game.destroy())
  socket.on('close', () => game.destroy())
})

statSync(new URL('web/index.html', dist))
site.listen(8080, '127.0.0.1', () => {
  const exe = fileURLToPath(new URL('windows/SoloKart.exe', dist))
  const server = spawn(exe, ['--headless', '--', '--server', '--ws'], { windowsHide: true, stdio: 'inherit' })
  server.on('exit', code => process.exit(code ?? 1))
  process.on('exit', () => server.kill())
  process.on('SIGINT', () => process.exit(0))
  console.log(`网页 ${origin}/   Windows ws://127.0.0.1:8080/ws   Ctrl+C 停止`)
})
