import { flushPromises } from '@vue/test-utils'
import { beforeAll, beforeEach, expect, it, vi } from 'vitest'
import { joinInPlace } from '../../../app/javascript/lib/waitlist'

const spots = (inside) => ['top', 'bottom'].map((id) => `<div id="${id}" class="join-spot">${inside}</div>`).join('')
const form = '<form class="join" action="/waitlist"><input type="email" name="email"><button>Join</button></form>'
const joined = '<div class="joined" tabindex="-1"><p class="joined-card" hidden></p></div>'
const answer = (html) => vi.stubGlobal('fetch', vi.fn(async () => new Response(html)))
const join = async (email) => {
  document.querySelector('#bottom input').value = email
  document.querySelector('#bottom form').dispatchEvent(new Event('submit', { bubbles: true, cancelable: true }))
  await flushPromises()
}

beforeAll(joinInPlace)
beforeEach(() => { document.body.innerHTML = spots(form) })

it('swaps both forms for the list, with the address on it', async () => {
  answer(spots(joined))
  await join(' ann@example.com ')
  expect([...document.querySelectorAll('.joined-card')].map((el) => [el.textContent, el.hidden])).toEqual([['ann@example.com', false], ['ann@example.com', false]])
  expect(document.activeElement).toBe(document.querySelector('#bottom .joined'))
})

it('goes back to the box it was typed in when the address is refused', async () => {
  answer(spots(`<p role="alert">Check it</p>${form}`))
  await join('ann@')
  expect(document.querySelectorAll('[role=alert]')).toHaveLength(2)
  expect(document.activeElement).toBe(document.querySelector('#bottom input'))
})

it('sends the form the usual way when the answer isn’t the landing page', async () => {
  const submit = vi.spyOn(HTMLFormElement.prototype, 'submit').mockImplementation(() => {})
  answer('<h1>Too many tries</h1>')
  await join('ann@example.com')
  expect(submit).toHaveBeenCalledOnce()
})

it('sends once, however often it is pressed', async () => {
  answer(spots(joined))
  const again = document.querySelector('#bottom form')
  again.dispatchEvent(new Event('submit', { bubbles: true, cancelable: true }))
  again.dispatchEvent(new Event('submit', { bubbles: true, cancelable: true }))
  await flushPromises()
  expect(fetch).toHaveBeenCalledOnce()
})
