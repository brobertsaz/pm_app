import { jiggle, still } from './motion'

// Joins without leaving the page, and the address you typed flops onto the list as a jelly card.
// The answer is the page the server would have shown anyway, so without this the form simply works the usual way.
export function joinInPlace() {
  document.addEventListener('submit', async (event) => {
    const form = event.target.closest('.join')
    if (!form) return
    event.preventDefault()
    const button = form.querySelector('button')
    if (button.disabled) return
    button.disabled = true

    const field = form.querySelector('[type=email]')
    const [email, from] = [field.value.trim(), field.getBoundingClientRect()]
    let page
    try {
      const answer = await fetch(form.action, { method: 'POST', body: new FormData(form) })
      page = new DOMParser().parseFromString(await answer.text(), 'text/html')
      if (!page.querySelector('.join-spot')) throw new Error('Not the landing page')
    } catch {
      return form.submit() // the browser shows what went wrong
    }

    const { id } = form.closest('.join-spot')
    document.querySelectorAll('.join-spot').forEach((spot) => spot.replaceWith(page.getElementById(spot.id)))
    const spot = document.getElementById(id)
    const joined = spot.querySelector('.joined')
    if (!joined) return spot.querySelector('[type=email]').focus()

    document.querySelectorAll('.joined-card').forEach((card) => {
      card.textContent = email
      card.hidden = false
    })
    joined.focus({ preventScroll: true })
    joined.scrollIntoView({ block: 'nearest' })
    flop(joined, from)
  })
}

// Up out of the box it was typed in, over, and down onto the list
function flop(list, from) {
  if (still()) return
  const card = list.querySelector('.joined-card')
  const to = card.getBoundingClientRect()
  const [x, y] = [from.left - to.left, from.top - to.top]
  card.animate([
    { transform: `translate(${x}px, ${y}px)`, easing: 'cubic-bezier(0.2, 0.7, 0.4, 1)' },
    { transform: `translate(${x * 0.5 + 14}px, ${Math.min(y, 0) - 90}px) rotate(-11deg) scale(1.06)`, offset: 0.5, easing: 'cubic-bezier(0.6, 0, 0.9, 0.5)' },
    { transform: 'none' }
  ], { duration: 640 }).finished.then(() => {
    jiggle(card, 1.8)
    jiggle(list, 0.5)
  }).catch(() => {})
}
