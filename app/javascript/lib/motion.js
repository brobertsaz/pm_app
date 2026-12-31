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

const within = (value, limit) => Math.max(-limit, Math.min(limit, value))

// A soft body: it leans against the way it is pulled, stretches along it, and jiggles a few times before it is still.
// Tall things are firmer, or the far end of a long list would swing right across the board.
class Jelly {
  constructor(height) {
    this.firmness = Math.min(1, 170 / height)
    this.lean = new Spring(0, 480, 8) // degrees, sideways
    this.slant = new Spring(0, 480, 8) // degrees, up and down
    this.stretch = new Spring(0, 480, 8) // share of its width gained, and of its height lost
  }

  get springs() { return [this.lean, this.slant, this.stretch] }

  // side: -1 to 1, how much more of it is on the right of the pointer than on the left
  pull(vx, vy, side) {
    this.lean.target = within(vx * -0.013, 14) * this.firmness
    this.slant.target = within(vy * -0.005 * side, 4) * this.firmness
    this.stretch.target = within((Math.abs(vx) - Math.abs(vy)) * 0.0001, 0.12) * this.firmness
  }

  // Flattens it, and the springs do the rest
  bump(strength) {
    this.stretch.velocity += 2.6 * strength * this.firmness
    this.lean.velocity += (this.lean.velocity < 0 ? -90 : 90) * strength * this.firmness
  }

  step(seconds) { this.springs.forEach((spring) => spring.step(seconds)) }

  get resting() { return this.lean.resting(0.12) && this.slant.resting(0.12) && this.stretch.resting(0.002) }

  transform(size = 1) {
    return `skew(${this.lean.value}deg, ${this.slant.value}deg) scale(${size * (1 + this.stretch.value)}, ${size * (1 - this.stretch.value)})`
  }
}

// Plays out the rest of a wobble on the element itself. It is worked out ahead, so the browser can run it on its own,
// and added to whatever else is moving the element.
const wobbling = new WeakSet()
function wobble(el, jelly, lift = null, transformOrigin = '50% 50%') {
  const frames = []
  const add = () => frames.push({ transform: jelly.transform(lift?.value), transformOrigin })
  add()
  while (!(jelly.resting && (!lift || lift.resting(0.004))) && frames.length < 120) {
    for (let i = 0; i < 4; i++) {
      jelly.step(1 / 240)
      lift?.step(1 / 240)
    }
    add()
  }
  frames.push({ transform: 'skew(0deg, 0deg) scale(1, 1)', transformOrigin })
  wobbling.add(el)
  el.animate(frames, { duration: (frames.length - 1) * (1000 / 60), composite: 'add' }).finished.catch(() => {}).finally(() => wobbling.delete(el))
}

export function jiggle(el, strength = 1) {
  if (!el || still() || wobbling.has(el)) return
  const jelly = new Jelly(el.offsetHeight)
  jelly.bump(strength)
  wobble(el, jelly)
}

// The bump travels outwards, weaker each time
export function jiggleAround(el, strength = 0.5) {
  let [before, after] = [el.previousElementSibling, el.nextElementSibling]
  for (let i = 0; i < 3; i++, strength *= 0.55) {
    const [a, b, power] = [before, after, strength]
    setTimeout(() => { jiggle(a, power); jiggle(b, power) }, i * 45)
    before = before?.previousElementSibling
    after = after?.nextElementSibling
  }
}

// A copy of `el` is held at the spot it was picked up, and wobbles like jelly as it is carried.
// Let go with drop(el) and it keeps its momentum until it lands on that element.
export function carry(el, pointer) {
  const box = el.getBoundingClientRect()
  const grab = { x: pointer.clientX - box.left, y: pointer.clientY - box.top }
  const copy = el.cloneNode(true)
  copy.style.setProperty('--tint', getComputedStyle(el).getPropertyValue('--tint')) // it leaves the list it gets its colour from
  copy.classList.remove('drag-ghost')
  copy.classList.add('carried')
  copy.setAttribute('aria-hidden', 'true')
  Object.assign(copy.style, { width: `${box.width}px`, height: `${box.height}px`, transformOrigin: `${grab.x}px ${grab.y}px` })
  document.body.append(copy)

  const calm = still()
  const x = new Spring(box.left, 320, 30)
  const y = new Spring(box.top, 320, 30)
  const jelly = new Jelly(box.height)
  const side = 1 - (2 * grab.x) / box.width
  const lift = new Spring(1, 300, 20)
  lift.target = calm ? 1 : 1.04

  let landing = null
  let landed = false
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
      if (!landed && Math.hypot(x.target - x.value, y.target - y.value) < 10) {
        landed = true
        jelly.bump(0.6 + Math.min(Math.hypot(x.velocity, y.velocity) / 2500, 0.6))
        jiggleAround(landing)
      }
    } else if (left > 0) {
      // In the hand it tracks the pointer exactly; only its shape lags behind
      const speed = (x.target - x.value) / left
      x.velocity += (speed - x.velocity) * 0.3
      y.velocity += ((y.target - y.value) / left - y.velocity) * 0.3
      x.value = x.target
      y.value = y.target
      if (!calm) jelly.pull(x.velocity, y.velocity, side)
    }

    for (; left > 0; left -= 0.004) {
      const step = Math.min(left, 0.004)
      if (landing) { x.step(step); y.step(step) }
      jelly.step(step)
      lift.step(step)
    }

    copy.style.transform = `translate3d(${x.value}px, ${y.value}px, 0) ${jelly.transform(lift.value)}`
    if (landed && x.resting(0.5) && y.resting(0.5)) {
      // Home. The real one takes over mid-wobble, so it can be picked up again straight away.
      finish()
      return wobble(landing, jelly, lift, copy.style.transformOrigin)
    }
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
      jelly.pull(0, 0, 0)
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
  if (!el || still()) return
  el.animate({ transform: ['translateY(-10px) scale(0.96)', 'none'], opacity: [0.4, 1] }, settle())
  jiggle(el, 0.6)
}

// Comes loose at the left, swings on that corner, then falls off the page
export function fall(el) {
  if (still()) return
  const box = el.getBoundingClientRect()
  const copy = el.cloneNode(true)
  copy.style.setProperty('--tint', getComputedStyle(el).getPropertyValue('--tint')) // it leaves the list it gets its colour from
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
