import { jiggle, still } from './motion'

// A new install's first page: a small board falls into place, list by list and card by card, and every piece can be poked
export function welcome(board) {
  const pieces = [...board.querySelectorAll('.welcome-list')].flatMap((list, column) => [
    { el: list, delay: 150 + column * 140, height: 260 },
    ...[...list.children].map((el, row) => ({ el, delay: 720 + column * 110 + row * 190, height: 200 }))
  ])

  board.addEventListener('pointerover', ({ target }) => jiggle(target.closest('.welcome-card'), 0.9))
  board.addEventListener('pointerdown', ({ target }) => jiggle(target.closest('.welcome-list'), 1.2))
  if (still()) return

  pieces.forEach(({ el, delay, height }) => {
    el.animate([
      { transform: `translateY(-${height}px) rotate(-6deg)`, opacity: 0, easing: 'cubic-bezier(0.5, 0, 0.9, 0.6)' },
      { opacity: 1, offset: 0.3 },
      { transform: 'none', opacity: 1 }
    ], { delay, duration: 380, fill: 'backwards' }).finished.then(() => jiggle(el, 1.3))
  })
}
