import { readFileSync } from 'node:fs'
import { expect, it, vi } from 'vitest'

it('counts its made-up dates from today, and keeps them right as cards move', async () => {
  vi.useFakeTimers({ now: new Date(2026, 11, 31, 9), toFake: ['Date'] })
  vi.stubGlobal('IntersectionObserver', class { observe() {} disconnect() {} })
  document.documentElement.innerHTML = readFileSync('site/index.html', 'utf8')
  await import('../../site/landing.js')

  const due = (title) => {
    const chip = [...document.querySelectorAll('.demo-card')].find((card) => card.textContent.includes(title)).querySelector('.due-chip')
    return [chip.textContent, chip.className.trim()]
  }
  expect(due('Pack the kitchen')).toEqual(['2 days late', 'due-chip late'])
  expect(due('Book the van')).toEqual(['Today', 'due-chip soon'])
  expect(due('Measure the sofa')).toEqual(['Saturday', 'due-chip'])
  expect(due('Sign the lease')).toEqual(['Dec 19', 'due-chip finished'])
  expect(document.querySelector('.landed .finished').textContent).toBe('Dec 19')

  const card = document.querySelector('.demo-card')
  const press = (key) => card.dispatchEvent(new KeyboardEvent('keydown', { key, bubbles: true, cancelable: true }))
  press('ArrowRight')
  press('ArrowRight')
  expect(due('Pack the kitchen')).toEqual(['Dec 29', 'due-chip finished'])
  expect([...document.querySelectorAll('[data-count]')].map((el) => el.textContent)).toEqual(['2', '2', '3'])
  expect(document.querySelector('[data-moved]').textContent).toBe('Done, 1 of 3')
  press('ArrowLeft')
  expect(due('Pack the kitchen')).toEqual(['2 days late', 'due-chip late'])
})
