import { flushPromises } from '@vue/test-utils'
import Sortable from 'sortablejs'
import { beforeEach, describe, expect, it, vi } from 'vitest'
import Board from '../../../app/javascript/components/Board.vue'
import { watchBoard } from '../../../app/javascript/lib/live'
import { toast } from '../../../app/javascript/lib/toast'
import { board, card, details, list, refuse, requests, serve, show } from '../helpers'

vi.mock('../../../app/javascript/lib/live', () => ({ watchBoard: vi.fn(() => () => {}) }))

let todo, done, paint, sink, tile, data
beforeEach(() => {
  vi.useFakeTimers({ toFake: ['Date'], now: new Date(2026, 5, 10, 9) })
  paint = card('Paint walls', { due_on: '2026-06-01', label_ids: [7], person_ids: [2] })
  sink = card('Fit sink', { due_on: '2026-06-12', blocker_ids: [paint.id] })
  tile = card('Buy tile')
  todo = list('To do', [paint, sink, tile])
  done = list('Done', [], { done: true })
  data = board([todo, done], { labels: [{ id: 7, name: 'Urgent', color: 'rose' }], people: [{ id: 1, name: 'Olive' }, { id: 2, name: 'Max' }] })
})

const open = async (more = {}) => {
  const page = show(Board, { board: data, ...more })
  await flushPromises()
  return page
}
// What the server would say the board is now
const saved = (lists) => ({ ...JSON.parse(JSON.stringify(data)), lists })
const column = (page, name) => page.findAll('section.list').find((l) => l.find('h2, strong').text() === name)
const titles = (page, name) => column(page, name).findAll('.card').filter((c) => c.isVisible()).map((c) => c.find('a').text())
const option = async (page, name, text) => {
  await column(page, name).findAll('.items button').find((b) => b.text() === text).trigger('click')
  await flushPromises()
}

describe('cards', () => {
  it('say what matters about them', async () => {
    const page = await open()
    const [first, second] = column(page, 'To do').findAll('.card')
    expect(first.text()).toContain('9 days late')
    expect(first.text()).toContain('Urgent')
    expect(second.text()).toContain('Waiting on 1')
  })

  it('are added one after another, keeping what was typed if that fails', async () => {
    const answers = [card('Grout'), refuse('Too long')]
    const calls = serve({ [`POST /lists/${todo.id}/cards`]: () => answers.shift() })
    const page = await open()
    await column(page, 'To do').find('.add').trigger('click')
    const box = page.field('Card title')
    await box.setValue(' Grout ')
    await box.trigger('keydown', { key: 'Enter' })
    await flushPromises()
    expect(titles(page, 'To do').at(-1)).toBe('Grout')
    expect(box.element.value).toBe('')
    await box.setValue('Long')
    await box.trigger('keydown', { key: 'Enter' })
    await flushPromises()
    expect(box.element.value).toBe('Long')
    await box.setValue('   ')
    await box.trigger('keydown', { key: 'Enter' })
    expect(calls.map((c) => c.body)).toEqual([{ card: { title: 'Grout' } }, { card: { title: 'Long' } }])
  })

  it('moves by dragging, and goes back if the server refuses', async () => {
    const calls = serve({ [`POST /cards/${sink.id}/move`]: refuse('Not there'), 'GET /boards/1.json': () => saved([{ ...todo, cards: [paint, sink, tile] }, done]) })
    const page = await open()
    const [from, to] = ['To do', 'Done'].map((name) => column(page, name).find('.cards').element)
    const item = from.children[1]
    to.append(item)
    Sortable.get(from).options.onEnd({ item, from, to, oldIndex: 1, newIndex: 0 })
    await page.vm.$nextTick()
    expect([titles(page, 'To do'), titles(page, 'Done')]).toEqual([['Paint walls', 'Buy tile'], ['Fit sink']])
    await flushPromises()
    expect(calls[0].body).toEqual({ list_id: done.id, position: 0 })
    expect(titles(page, 'To do')).toEqual(['Paint walls', 'Fit sink', 'Buy tile'])
    expect(toast.text).toBe('Not there')
  })

  it('stays put when dropped where it was', async () => {
    const calls = serve({})
    const page = await open()
    const from = column(page, 'To do').find('.cards').element
    Sortable.get(from).options.onEnd({ item: from.children[0], from, to: from, oldIndex: 0, newIndex: 0 })
    await flushPromises()
    expect(calls).toEqual([])
    expect(titles(page, 'To do')[0]).toBe('Paint walls')
  })
})

describe('the filter', () => {
  const filter = async (page, label, value) => {
    await page.field(label).setValue(value)
    return titles(page, 'To do')
  }

  it('narrows by words, label, person and date, and clears when closed', async () => {
    const page = await open()
    await page.press('Filter')
    expect(await filter(page, 'Words in the title', 'walls paint')).toEqual(['Paint walls'])
    expect(page.find('.filters [role=status]').text()).toBe('1 of 3 cards')
    await filter(page, 'Words in the title', '')
    expect(await filter(page, 'Label', 7)).toEqual(['Paint walls'])
    await page.findAll('[aria-label="Label"] option')[0].setSelected()
    expect(await filter(page, 'Person', 2)).toEqual(['Paint walls'])
    expect(await filter(page, 'Person', 0)).toEqual(['Fit sink', 'Buy tile'])
    await page.findAll('[aria-label="Person"] option')[0].setSelected()
    expect(await filter(page, 'Due date', 'late')).toEqual(['Paint walls'])
    expect(await filter(page, 'Due date', 'week')).toEqual(['Fit sink'])
    expect(await filter(page, 'Due date', 'none')).toEqual(['Buy tile'])
    expect(await filter(page, 'Due date', 'waiting')).toEqual(['Fit sink'])
    await page.press('Filter')
    expect(titles(page, 'To do')).toHaveLength(3)
  })

  it('limits what a list’s menu acts on to what is showing', async () => {
    const calls = serve({ [`POST /lists/${todo.id}/archive_cards`]: null, [`POST /lists/${todo.id}/arrange`]: null, 'GET /boards/1.json': () => saved([{ ...todo, cards: [paint, tile] }, done]) })
    const page = await open()
    await page.press('Filter')
    await page.field('Words in the title').setValue('sink')
    await option(page, 'To do', 'Archive 1 card')
    expect(calls[0].body).toEqual({ card_ids: [sink.id] })
    expect(toast.text).toBe('Archived 1 card')
    toast.undo()
    await flushPromises()
    expect(calls.find((c) => c.request.endsWith('/arrange')).body).toEqual({ card_ids: [paint.id, sink.id, tile.id] })
  })
})

describe('lists', () => {
  it('sorts by date with undated cards last', async () => {
    todo.cards.reverse()
    data = board([todo, done])
    const calls = serve({ [`POST /lists/${todo.id}/arrange`]: null, 'GET /boards/1.json': () => saved([todo, done]) })
    await option(await open(), 'To do', 'Sort by due date')
    expect(calls[0].body).toEqual({ card_ids: [paint.id, sink.id, tile.id] })
  })

  it('moves every card to another list', async () => {
    const calls = serve({ [`POST /lists/${done.id}/arrange`]: null, 'GET /boards/1.json': () => saved([{ ...todo, cards: [] }, { ...done, cards: [paint, sink, tile] }]) })
    const page = await open()
    await option(page, 'To do', 'Move 3 cards')
    await page.find('.gather').trigger('submit')
    await flushPromises()
    expect(calls[0].body).toEqual({ card_ids: [paint.id, sink.id, tile.id] })
    expect(titles(page, 'Done')).toHaveLength(3)
  })

  it('renames on Enter, and not on Escape or when empty', async () => {
    const calls = serve({ [`PATCH /lists/${todo.id}`]: {} })
    const page = await open()
    const rename = async (value, key) => {
      await page.findAll('.list-head h2')[0].trigger('click')
      const box = page.field('List name')
      await box.setValue(value)
      await box.trigger('keydown', { key })
      if (box.exists() && page.field('List name').exists()) await box.trigger('blur')
      await flushPromises()
    }
    await rename('No', 'Escape')
    await rename('  ', 'Enter')
    expect(calls).toEqual([])
    await rename(' Next ', 'Enter')
    expect(calls[0].body).toEqual({ list: { name: 'Next' } })
    expect(column(page, 'Next')).toBeDefined()
  })

  it('moves, folds, recolours, finishes in and archives', async () => {
    const calls = serve({ [`PATCH /lists/${todo.id}`]: {}, [`POST /lists/${done.id}/archive`]: null })
    const page = await open()
    await option(page, 'To do', 'Move right')
    expect(page.findAll('.list-head h2').map((h) => h.text())).toEqual(['Done', 'To do'])
    await column(page, 'To do').find('.list-color [value="rose"]').trigger('change')
    await option(page, 'To do', 'Use for finished cards')
    expect(column(page, 'To do').text()).not.toContain('late')
    await option(page, 'To do', 'Fold to the side')
    await page.press('Unfold To do, 3 cards')
    await option(page, 'Done', 'Archive list')
    expect(calls.map((c) => c.body?.list)).toEqual([{ position: 1 }, { color: 'rose' }, { done: true }, { collapsed: true }, { collapsed: false }, undefined])
    expect(column(page, 'Done')).toBeUndefined()
  })

  it('is added by name', async () => {
    serve({ 'POST /boards/1/lists': ({ list: { name } }) => list(name) })
    const page = await open()
    await page.field('New list name').setValue('Later')
    await page.find('.new-list').trigger('submit')
    await flushPromises()
    expect(column(page, 'Later')).toBeDefined()
  })
})

describe('an open card', () => {
  const dialog = (page) => page.find('.card-dialog')
  const openPaint = async (routes = {}) => {
    const calls = serve({ [`GET /cards/${paint.id}`]: details(paint, { description: 'Two coats' }), ...routes })
    const page = await open()
    await column(page, 'To do').find('a').trigger('click')
    await flushPromises()
    return [page, calls]
  }

  it('has its own address, and closes back to the board’s', async () => {
    const [page] = await openPaint()
    expect(window.location.search).toBe(`?card=${paint.id}`)
    expect(page.find('#card-description').element.value).toBe('Two coats')
    await page.press('Close')
    expect(dialog(page).exists()).toBe(false)
    expect(window.location.search).toBe('')
  })

  it('opens from its address', async () => {
    window.history.replaceState(null, '', `?card=${sink.id}`)
    serve({})
    const page = await open({ linked: details(sink, { description: 'Oak' }) })
    expect(page.find('#card-title').element.value).toBe('Fit sink')
    expect(page.find('#card-description').element.value).toBe('Oak')
  })

  it('goes to the list for finished cards, and shows when the next one is due', async () => {
    const next = card('Paint walls', { due_on: '2026-06-08' })
    const [page, calls] = await openPaint({ [`POST /cards/${paint.id}/move`]: { card: {}, added: next } })
    await page.press('Mark done')
    expect(calls.at(-1).body).toEqual({ list_id: done.id, position: 0 })
    expect(titles(page, 'Done')).toEqual(['Paint walls'])
    expect(titles(page, 'To do').at(-1)).toBe('Paint walls')
    expect(toast.text).toBe('Next one is due 2 days late')
  })

  it('leaves the board when archived, and can be put back', async () => {
    const [page, calls] = await openPaint({ [`POST /cards/${paint.id}/archive`]: null, [`POST /cards/${paint.id}/restore`]: null, 'GET /boards/1.json': () => saved([todo, done]) })
    await page.press('Archive card')
    expect(dialog(page).exists()).toBe(false)
    expect(titles(page, 'To do')).not.toContain('Paint walls')
    toast.undo()
    await flushPromises()
    expect(requests(calls)).toContain(`POST /cards/${paint.id}/restore`)
  })
})

describe('other people’s changes', () => {
  const news = async () => {
    watchBoard.mock.calls.at(-1)[1]()
    await flushPromises()
  }
  beforeEach(() => vi.useFakeTimers({ toFake: ['Date', 'setTimeout', 'clearTimeout'], now: new Date(2026, 5, 10, 9) }))

  it('appear', async () => {
    serve({ 'GET /boards/1.json': () => saved([todo, { ...done, cards: [card('Theirs')] }]) })
    const page = await open()
    await news()
    expect(titles(page, 'Done')).toEqual(['Theirs'])
  })

  it('wait while a list is being renamed', async () => {
    const calls = serve({ 'GET /boards/1.json': () => saved([todo, { ...done, cards: [card('Theirs')] }]) })
    const page = await open()
    await page.findAll('.list-head h2')[0].trigger('click')
    await news()
    expect(calls).toEqual([])
    await page.field('List name').trigger('keydown', { key: 'Escape' })
    await vi.advanceTimersByTimeAsync(300)
    await flushPromises()
    expect(titles(page, 'Done')).toEqual(['Theirs'])
  })

  it('are asked for again when something was changed here in the meantime', async () => {
    let answer
    const answers = [new Promise((resolve) => { answer = resolve }), saved([{ ...todo, name: 'Fresh' }, done])]
    serve({ 'GET /boards/1.json': () => answers.shift(), [`PATCH /lists/${todo.id}`]: {} })
    const page = await open()
    await news()
    await column(page, 'To do').find('.list-color [value="rose"]').trigger('change')
    await flushPromises()
    answer(saved([{ ...todo, name: 'Out of date' }, done]))
    await flushPromises()
    expect(column(page, 'Out of date')).toBeUndefined()
    await vi.advanceTimersByTimeAsync(300)
    await flushPromises()
    expect(column(page, 'Fresh')).toBeDefined()
  })

  it('close a card someone deleted', async () => {
    window.history.replaceState(null, '', `?card=${sink.id}`)
    serve({ 'GET /boards/1.json': () => saved([{ ...todo, cards: [paint] }, done]), [`GET /cards/${sink.id}`]: refuse('Gone', 404) })
    const page = await open({ linked: details(sink) })
    await news()
    expect(page.find('.card-dialog').exists()).toBe(false)
    expect(toast.text).toBe('Someone deleted that card')
  })

  it('send away someone who is no longer on the board, but not for a bad connection', async () => {
    const answers = [refuse('Down', 503), refuse('Gone', 404)]
    serve({ 'GET /boards/1.json': () => answers.shift() })
    await open()
    const location = { href: '' }
    vi.stubGlobal('window', Object.create(window, { location: { value: location } }))
    await news()
    expect(location.href).toBe('')
    await news()
    expect(location.href).toBe('/boards')
  })
})
