import Sortable from 'sortablejs'
import { dueLabel, dueTone, toDay } from '../app/javascript/lib/dates'
import { carry, jiggle, jiggleAround, still } from '../app/javascript/lib/motion'
import { dropImport } from './drop'

// The page is a plain file, so its made-up due dates are counted from the day someone reads it
function showDue(chip, done) {
  const day = new Date()
  day.setDate(day.getDate() + Number(chip.dataset.due))
  chip.className = `due-chip ${dueTone(toDay(day), done) || ''}`
  chip.textContent = dueLabel(toDay(day), done)
}
document.querySelectorAll('[data-due]').forEach((chip) => showDue(chip, chip.classList.contains('finished')))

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
    settle(item)
  }
}))

// What the app does when a card changes list: the counts follow, and a finished card shows its day instead of how late it is
function settle(card) {
  document.querySelectorAll('.demo-list').forEach((el) => { el.querySelector('[data-count]').textContent = el.querySelectorAll('li').length })
  const due = card.querySelector('.due-chip')
  if (!due) return
  showDue(due, 'done' in card.closest('.demo-list').dataset)
}

// The same board, by keyboard
document.querySelector('.demo').addEventListener('keydown', (event) => {
  const card = event.target.closest('.demo-card')
  if (!card || event.altKey || event.ctrlKey || event.metaKey || event.shiftKey) return
  const lists = [...document.querySelectorAll('.demo-list ul')]
  const list = card.parentElement
  const at = [...list.children].indexOf(card)
  const beside = { ArrowLeft: -1, ArrowRight: 1 }[event.key]
  if (beside) {
    const to = lists[lists.indexOf(list) + beside]
    event.preventDefault()
    if (!to) return
    to.insertBefore(card, to.children[at] || null)
  } else if (event.key === 'ArrowUp' || event.key === 'ArrowDown') {
    event.preventDefault()
    const next = event.key === 'ArrowUp' ? card.previousElementSibling : card.nextElementSibling
    if (!next) return
    next[event.key === 'ArrowUp' ? 'before' : 'after'](card)
  } else return
  settle(card)
  card.focus() // moving it takes the focus away
  jiggle(card)
  jiggleAround(card)
  const now = card.parentElement
  document.querySelector('[data-moved]').textContent = `${now.closest('.demo-list').dataset.name}, ${[...now.children].indexOf(card) + 1} of ${now.children.length}`
})

document.querySelectorAll('.extras dt').forEach((el) => ['pointerenter', 'pointerdown'].forEach((kind) => el.addEventListener(kind, () => jiggle(el, 1.2))))

dropImport(document.querySelector('.export'))

// The jelly comes after the words, and the page is complete without it
const stage = document.querySelector('[data-hero]')
const canSee3d = () => {
  try { return Boolean(document.createElement('canvas').getContext('webgl2', { failIfMajorPerformanceCaveat: true })) } catch { return false }
}

async function pour() {
  const heading = stage.querySelector('h1')
  const [{ createJelly }] = await Promise.all([
    import('./jelly'),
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
// Without the jelly there is nothing to flavour
if (canSee3d()) pour().catch(() => {
  stage.classList.remove('live')
  stage.querySelector('.flavours').hidden = true
})
