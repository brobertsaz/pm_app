import { nextTick } from 'vue'

export const still = () => window.matchMedia('(prefers-reduced-motion: reduce)').matches

// The curve and time from _tokens.scss, so scripted and CSS movement match
const token = (name) => getComputedStyle(document.documentElement).getPropertyValue(name).trim()
const settle = () => ({ duration: parseFloat(token('--spring-time')), easing: token('--spring') })

class Spring {
  constructor(value, stiffness, damping) {
    Object.assign(this, { value, target: value, velocity: 0, stiffness, damping })
  }

  step(seconds) {
    this.velocity += ((this.target - this.value) * this.stiffness - this.velocity * this.damping) * seconds
    this.value += this.velocity * seconds
  }

  resting(within) {
    return Math.abs(this.target - this.value) < within && Math.abs(this.velocity) < within * 20
  }
}

const MAX_TILT = 11 // degrees

// A copy of `el` hangs from the pointer at the spot it was picked up, swinging as it is carried.
// let go with drop(el) and it keeps its momentum until it lands on that element.
export function carry(el, pointer) {
  const box = el.getBoundingClientRect()
  const grab = { x: pointer.clientX - box.left, y: pointer.clientY - box.top }
  const copy = el.cloneNode(true)
  copy.classList.remove('drag-ghost')
  copy.classList.add('carried')
  copy.setAttribute('aria-hidden', 'true')
  Object.assign(copy.style, { width: `${box.width}px`, height: `${box.height}px`, transformOrigin: `${grab.x}px ${grab.y}px` })
  document.body.append(copy)

  const calm = still()
  const x = new Spring(box.left, 320, 30)
  const y = new Spring(box.top, 320, 30)
  const tilt = new Spring(0, 170, 11)
  const lift = new Spring(1, 300, 20)
  lift.target = calm ? 1 : 1.04

  let landing = null
  let last = performance.now()
  let frame

  const follow = (event) => {
    x.target = event.clientX - grab.x
    y.target = event.clientY - grab.y
  }
  document.addEventListener('pointermove', follow, { passive: true })

  const finish = () => {
    cancelAnimationFrame(frame)
    document.removeEventListener('pointermove', follow)
    copy.remove()
    if (landing) landing.style.opacity = ''
  }

  const tick = (now) => {
    // Small fixed steps keep the springs stable when a frame is late
    let left = Math.min((now - last) / 1000, 0.05)
    last = now

    if (landing) {
      if (!landing.isConnected) return finish()
      const home = landing.getBoundingClientRect() // read every frame, since the list may still be moving
      x.target = home.left
      y.target = home.top
    } else if (left > 0) {
      // In the hand it tracks the pointer exactly; only the swing lags behind
      const speed = (x.target - x.value) / left
      x.velocity += (speed - x.velocity) * 0.3
      y.velocity += ((y.target - y.value) / left - y.velocity) * 0.3
      x.value = x.target
      y.value = y.target
      tilt.target = calm ? 0 : Math.max(-MAX_TILT, Math.min(MAX_TILT, x.velocity * 0.012))
    }

    for (; left > 0; left -= 0.004) {
      const step = Math.min(left, 0.004)
      if (landing) { x.step(step); y.step(step) }
      tilt.step(step)
      lift.step(step)
    }

    copy.style.transform = `translate3d(${x.value}px, ${y.value}px, 0) rotate(${tilt.value}deg) scale(${lift.value})`
    if (landing && x.resting(0.5) && y.resting(0.5) && tilt.resting(0.2) && lift.resting(0.004)) return finish()
    frame = requestAnimationFrame(tick)
  }
  tick(last)

  return {
    drop(target) {
      document.removeEventListener('pointermove', follow)
      if (!target || calm) return finish()
      landing = target
      landing.style.opacity = '0'
      copy.classList.add('landing')
      tilt.target = 0
      lift.target = 1
      x.velocity = Math.max(-2500, Math.min(2500, x.velocity))
      y.velocity = Math.max(-2500, Math.min(2500, y.velocity))
    }
  }
}

// Change the page, then slide everything matching `selector` from where it was to where it is now
export async function slide(root, selector, change) {
  const before = new Map([...root.querySelectorAll(selector)].map((el) => [el, el.getBoundingClientRect()]))
  change()
  await nextTick()
  if (still()) return

  const moves = new Map()
  root.querySelectorAll(selector).forEach((el) => {
    const was = before.get(el)
    const is = el.getBoundingClientRect()
    moves.set(el, was ? [was.left - is.left, was.top - is.top] : null)
  })
  moves.forEach((move, el) => {
    if (!move) return arrive(el)
    // A parent that also moves carries its children, so only the difference is left to do
    const outer = moves.get(el.parentElement.closest(selector)) || [0, 0]
    const [dx, dy] = [move[0] - outer[0], move[1] - outer[1]]
    if (dx || dy) el.animate({ transform: [`translate(${dx}px, ${dy}px)`, 'none'] }, settle())
  })
}

export function arrive(el) {
  if (el && !still()) el.animate({ transform: ['translateY(-10px) scale(0.96)', 'none'], opacity: [0.4, 1] }, settle())
}

// Comes loose at the left, swings on that corner, then falls off the page
export function fall(el) {
  if (still()) return
  const box = el.getBoundingClientRect()
  const copy = el.cloneNode(true)
  copy.classList.add('carried')
  copy.setAttribute('aria-hidden', 'true')
  Object.assign(copy.style, { left: `${box.left}px`, top: `${box.top}px`, width: `${box.width}px`, height: `${box.height}px`, transformOrigin: '28px 50%' })
  document.body.append(copy)
  const drop = window.innerHeight - box.top + box.width * 0.2
  copy.animate([
    { transform: 'none', easing: 'cubic-bezier(0.5, 0, 0.7, 0.6)' },
    { transform: 'rotate(7deg)', offset: 0.24, easing: 'ease-in-out' },
    { transform: 'rotate(4deg)', offset: 0.4, easing: 'cubic-bezier(0.55, 0, 1, 0.6)' },
    { transform: `translateY(${drop}px) rotate(16deg)` }
  ], { duration: 780, fill: 'forwards' }).finished.finally(() => copy.remove())
}

// Lets the browser morph whatever carries the same view-transition-name before and after the change
let current
export async function morph(change) {
  if (!document.startViewTransition || still()) return change()
  const root = document.documentElement
  root.classList.add('morphing')
  const transition = document.startViewTransition(async () => {
    change()
    await nextTick()
  })
  current = transition
  await transition.finished.catch(() => {})
  if (current === transition) root.classList.remove('morphing')
}
