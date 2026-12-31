import { jiggle, still } from '../app/javascript/lib/motion'

// The export file falls, squashes flat, and bursts into the board it turns into.
// The board is there without it: before the file has landed the page only hides what is still below the screen.
export function dropImport(section) {
  const stage = section.querySelector('.landing-board')
  const file = stage.querySelector('.export-file')
  const again = stage.querySelector('button')
  const all = (selector) => [...section.querySelectorAll(selector)]
  const spring = getComputedStyle(document.documentElement).getPropertyValue('--spring').trim()
  let playing = []
  let timers = []

  const animate = (el, frames, options) => playing.push(el.animate(frames, { fill: 'backwards', ...options }))

  // From (x, y) away to its own place, then the app's own wobble as it arrives
  const land = (el, delay, [x, y], size = 0.2) => {
    animate(el, { transform: [`translate(${x}px, ${y}px) scale(${size})`, 'none'], easing: spring }, { delay, duration: 520 })
    animate(el, { opacity: [0, 1] }, { delay, duration: 60 })
    timers.push(setTimeout(() => jiggle(el, 1.1), delay + 260))
  }

  function stop() {
    timers.forEach(clearTimeout)
    playing.forEach((animation) => animation.cancel())
    timers = []
    playing = []
  }

  function play() {
    stop()
    stage.classList.remove('waiting')
    if (still()) return
    // Measured before anything moves
    const centre = (el) => {
      const box = el.getBoundingClientRect()
      return [box.left + box.width / 2, box.top + box.height / 2]
    }
    const from = centre(file)
    const away = (el, share = 1) => centre(el).map((at, i) => (from[i] - at) * share)
    const lists = all('.landed-list').map((el) => [el, away(el)])
    const cards = all('.landed-card').map((el) => [el, away(el, 0.4)])

    animate(file, [
      { transform: 'translateY(-560px) rotate(-14deg)', opacity: 0, easing: 'cubic-bezier(0.5, 0, 0.9, 0.6)' },
      { opacity: 1, offset: 0.1 },
      { transform: 'none', opacity: 1, offset: 0.46, easing: 'ease-out' },
      { transform: 'translateY(48px) scale(1.5, 0.42)', opacity: 1, offset: 0.6, easing: 'ease-in-out' },
      { transform: 'translateY(-24px) scale(0.78, 1.28)', opacity: 1, offset: 0.8 },
      { transform: 'scale(1.7, 1.6)', opacity: 0 }
    ], { duration: 1050 })
    lists.forEach(([el, gap], i) => land(el, 860 + i * 80, gap))
    cards.forEach(([el, gap], i) => land(el, 1160 + i * 80, gap, 0.4))
    all('.landed-card b, .landed-card .due-chip, .landed-card .steps-done').forEach((el, i) => land(el, 1900 + i * 70, [0, 0]))
    all('.landed-card .said').forEach((el) => land(el, 2550, [0, 0]))
    // Each promise lights up as the thing it promises turns up
    all('.comes.first li').forEach((el, i) => animate(el, { opacity: [0.3, 1], transform: ['none', 'translateX(10px)', 'none'], easing: 'ease-out' }, { delay: [900, 1300, 2000, 2550][i], duration: 480 }))
  }

  again.hidden = false
  again.addEventListener('click', play)

  // Falls once, when the board's place is well on screen
  let waiting = false
  const watch = new IntersectionObserver(([entry]) => {
    if (entry.isIntersecting) {
      watch.disconnect()
      play()
    } else if (!waiting && entry.boundingClientRect.top > 0) {
      waiting = true
      stage.classList.toggle('waiting', !still())
    }
  }, { rootMargin: '0px 0px -40% 0px' })
  watch.observe(stage)
}
