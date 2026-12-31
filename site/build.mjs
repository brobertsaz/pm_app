// Makes site/dist/index.html: the whole public page in one file, with nothing to run behind it.
// SITE_URL=https://example.com/ adds the picture that shows when someone shares the link, which needs a full address.
import { copyFile, mkdir, readFile, writeFile } from 'node:fs/promises'
import { extname } from 'node:path'
import * as esbuild from 'esbuild'
import * as sass from 'sass'

const at = (path) => new URL(path, import.meta.url)
const types = { '.webp': 'image/webp', '.png': 'image/png', '.svg': 'image/svg+xml' }

const { css } = sass.compile(at('landing.scss').pathname, { style: 'compressed', logger: sass.Logger.silent })
const { outputFiles: [script] } = await esbuild.build({
  entryPoints: [at('landing.js').pathname],
  bundle: true,
  minify: true,
  write: false,
  format: 'iife',
  define: { 'process.env.NODE_ENV': '"production"' }
})

const site = process.env.SITE_URL && new URL(process.env.SITE_URL).href
const share = site ? `<meta content="${site}" property="og:url">
  <meta content="${new URL('share.jpg', site)}" property="og:image">
  <meta content="A green jello card in front of the words Leave Trello. Bring your cards." property="og:image:alt">
  <meta content="summary_large_image" name="twitter:card">` : ''

let page = await readFile(at('index.html'), 'utf8')
for (const [, path] of page.matchAll(/(?:src|srcset|href)="([^"#:]+\.(?:webp|png|svg))"/g)) {
  const data = await readFile(at(path), 'base64')
  page = page.replaceAll(`"${path}"`, `"data:${types[extname(path)]};base64,${data}"`)
}
// Functions, because a $ in a plain replacement means something
page = page
  .replace('<!-- share -->', () => share)
  .replace('<!-- styles -->', () => `<style>${css}</style>`)
  .replace('<!-- script -->', () => `<script>${script.text.replaceAll('</script', '<\\/script')}</script>`)

await mkdir(at('dist/'), { recursive: true })
await writeFile(at('dist/index.html'), page)
if (site) await copyFile(at('share.jpg'), at('dist/share.jpg'))
console.log(`site/dist/index.html, ${Math.round(Buffer.byteLength(page) / 1024)} KB`)
