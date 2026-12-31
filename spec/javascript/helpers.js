import { flushPromises, mount } from '@vue/test-utils'
import { vi } from 'vitest'
import { reactive } from 'vue'

// Answers requests from a list like { 'POST /boards': { id: 1 } }. An answer can be a function of the body,
// or a refusal. Returns the requests made, in order; anything not listed fails the test that asked for it.
export function serve(routes) {
  const calls = []
  vi.stubGlobal('fetch', vi.fn(async (url, { method, body, headers }) => {
    const sent = typeof body === 'string' ? JSON.parse(body) : body
    calls.push({ request: `${method} ${url}`, body: sent, headers })
    const route = `${method} ${url}`
    if (!(route in routes)) throw new Error(`Nothing answers ${route}`)
    const answer = typeof routes[route] === 'function' ? await routes[route](sent) : routes[route]
    if (answer instanceof Refusal) return reply(answer.status, { error: answer.message })
    return answer === null ? new Response(null, { status: 204 }) : reply(200, answer)
  }))
  return calls
}

class Refusal {
  constructor(status, message) { Object.assign(this, { status, message }) }
}
export const refuse = (message, status = 422) => new Refusal(status, message)
const reply = (status, data) => new Response(JSON.stringify(data), { status, headers: { 'Content-Type': 'application/json' } })

export const requests = (calls, method) => calls.map((c) => c.request).filter((r) => !method || r.startsWith(method))

// Puts a component on the page, with ways to find things by what they say
export function show(component, props, options = {}) {
  const page = mount(component, { props, attachTo: document.body, ...options })
  const all = (selector, text) => page.findAll(selector).filter((el) => [el.text(), el.attributes('aria-label')].includes(text))
  page.button = (text) => all('button', text)[0]
  page.press = async (text) => {
    if (!page.button(text)) throw new Error(`No "${text}" button among: ${page.findAll('button').map((b) => b.text() || b.attributes('aria-label')).join(' | ')}`)
    await page.button(text).trigger('click')
    await flushPromises()
  }
  page.field = (label) => page.find(`[aria-label="${label}"]`)
  return page
}

let id = 100
export const card = (title, more = {}) => ({
  id: ++id, title, due_on: null, repeats: null, points: null, archived: false, described: false, label_ids: [], person_ids: [], blocker_ids: [],
  checklist: 0, checked: 0, comments: 0, files: 0, ...more
})
export const details = (from, more = {}) => ({ ...from, description: '', checklist_items: [], comment_list: [], file_list: [], blockers: [], ...more })
export const list = (name, cards = [], more = {}) => ({ id: ++id, name, color: 'blue', done: false, collapsed: false, cards, ...more })
// Reactive, as the board page hands it to its dialogs
export const board = (lists, more = {}) => reactive({
  id: 1, name: 'Kitchen', color: 'green', me: 1, owner_id: 1, people: [{ id: 1, name: 'Olive Oak' }], labels: [], lists, invite: null, trello: null, uses_points: false, ...more
})
