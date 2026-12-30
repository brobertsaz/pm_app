import Sortable from 'sortablejs'
import { carry, jiggle, jiggleAround, still } from './lib/motion'

// The board to play with: the app's own drag, with nothing saved
let held = null
let pointer = null
const note = (event) => { pointer = event }
document.addEventListener('pointerdown', note, { capture: true, passive: true })
document.addEventListener('pointermove', note, { capture: true, passive: true })

document.querySelectorAll('.demo-list ul').forEach((list) => Sortable.create(list, {
  group: 'demo',
  animation: still() ? 0 : 320,
  easing: getComputedStyle(document.documentElement).getPropertyValue('--spring').trim(),
  forceFallback: true,
  fallbackTolerance: 5,
  delay: 180,
  delayOnTouchOnly: true,
  ghostClass: 'drag-ghost',
  fallbackClass: 'drag-hidden',
  onStart: ({ item }) => { held = carry(item, pointer) },
  onChange: ({ item }) => jiggleAround(item, 0.35),
  onEnd: ({ item }) => {
    held?.drop(item)
    held = null
    document.querySelectorAll('.demo-list').forEach((el) => { el.querySelector('[data-count]').textContent = el.querySelectorAll('li').length })
  }
}))

document.querySelectorAll('.extras dt').forEach((el) => ['pointerenter', 'pointerdown'].forEach((kind) => el.addEventListener(kind, () => jiggle(el, 1.2))))

// The jelly comes after the words, and the page is complete without it
const stage = document.querySelector('[data-hero]')
const canSee3d = () => {
  try { return Boolean(document.createElement('canvas').getContext('webgl2', { failIfMajorPerformanceCaveat: true })) } catch { return false }
}

async function pour() {
  const heading = stage.querySelector('h1')
  const [{ createJelly }] = await Promise.all([
    import('./lib/jelly'),
    document.fonts.load('900 60px "Schibsted Grotesk"'), document.fonts.load('500 20px "Instrument Sans"')
  ])
  const flavours = stage.querySelector('.flavours')
  flavours.hidden = false // first, because the jelly sits above it
  const jelly = createJelly({ stage, canvas: stage.querySelector('canvas'), heading, spot: stage.querySelector('.spot'), calm: still(), onLost: (lost) => stage.classList.toggle('live', !lost) })
  const colours = () => {
    const style = getComputedStyle(stage)
    return ['--jelly', '--field', '--print'].map((name) => style.getPropertyValue(name).trim())
  }
  jelly.flavour(...colours())
  jelly.start()
  stage.classList.add('live')
  flavours.addEventListener('change', (event) => {
    stage.dataset.flavour = event.target.value
    jelly.pour(...colours())
  })
}
if (canSee3d()) pour()
