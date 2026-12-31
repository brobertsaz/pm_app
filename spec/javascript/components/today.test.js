import { flushPromises } from '@vue/test-utils'
import { beforeEach, describe, expect, it, vi } from 'vitest'
import Today from '../../../app/javascript/components/Today.vue'
import { toast } from '../../../app/javascript/lib/toast'
import { refuse, serve, show } from '../helpers'

const home = { id: 1, name: 'Home', color: 'green', shared: false, first_list: { id: 11, name: 'To do' }, done_list_id: 13 }
const shop = { ...home, id: 2, name: 'Shop', shared: true, first_list: { id: 21, name: 'To do' }, done_list_id: 23 }
const due = (id, title, due_on, more = {}) => ({ id, title, due_on, board_id: 1, list_id: 11, list: 'To do', position: 2, mine: true, ...more })
const open = (props = {}) => show(Today, { me: 5, cards: [], steps: [], boards: [home, shop], ...props })
const groups = (page) => page.findAll('.group').map((g) => [g.find('h2').text(), g.findAll('strong').map((t) => t.text())])
const tick = async (page, index = 0) => {
  await page.findAll('.tick input')[index].trigger('change')
  await flushPromises()
}

describe('Today', () => {
  beforeEach(() => {
    vi.useFakeTimers({ toFake: ['Date'] })
    vi.setSystemTime(new Date(2026, 5, 10, 9))
  })

  it('groups cards and steps by when they are due, soonest first', () => {
    const page = open({
      cards: [due(1, 'Next month', '2026-07-20'), due(2, 'Now', '2026-06-10'), due(3, 'Late', '2026-06-08'), due(4, 'Later still', '2026-06-01'), due(5, 'A week', '2026-06-17')],
      steps: [due(1, 'Cut', '2026-06-10', { card: 'Shelves', card_id: 9 })]
    })
    expect(groups(page)).toEqual([['Overdue', ['Later still', 'Late']], ['Due today', ['Now', 'Cut']], ['Next 7 days', ['A week']], ['Later', ['Next month']]])
    expect(page.text()).toContain('step in Shelves')
  })

  it('starts people off without a board, and says when nothing is due', () => {
    expect(open({ boards: [] }).text()).toContain('Make your first board')
    expect(open().text()).toContain('Nothing due')
  })

  it('can show only your own, and remembers that', async () => {
    const cards = [due(1, 'Mine', '2026-06-10'), due(2, 'Theirs', '2026-06-10', { mine: false, board_id: 2 })]
    const page = open({ cards })
    await page.find('[value="Just mine"]').setValue()
    expect(groups(page)).toEqual([['Due today', ['Mine']]])
    expect(groups(open({ cards }))).toEqual([['Due today', ['Mine']]])
    // Without a shared board there is nothing to choose, so nothing may be hidden either
    expect(groups(open({ cards, boards: [home, { ...shop, shared: false }] }))).toEqual([['Due today', ['Mine', 'Theirs']]])
  })

  it('adds a card, and makes it yours when only yours are showing', async () => {
    localStorage.setItem('whose', 'Just mine')
    const calls = serve({ 'POST /lists/21/cards': ({ card }) => ({ id: 50, ...card }) })
    const page = open()
    await page.findAll('[aria-label="Board"] option')[1].setSelected()
    await page.field('Card title').setValue('  Order stock ')
    await page.find('form.add').trigger('submit')
    await flushPromises()
    expect(calls[0].body).toEqual({ card: { title: 'Order stock', due_on: '2026-06-10', person_ids: [5] } })
    expect(groups(page)).toEqual([['Due today', ['Order stock']]])
    expect(page.field('Card title').element.value).toBe('')
  })

  it('keeps what was typed when it can’t be added', async () => {
    serve({ 'POST /lists/11/cards': refuse('Too long') })
    const page = open()
    await page.field('Card title').setValue('Paint')
    await page.find('form.add').trigger('submit')
    await flushPromises()
    expect(page.field('Card title').element.value).toBe('Paint')
    expect(toast.text).toBe('Too long')
  })

  it('finishes a card with its steps, and puts them all back', async () => {
    const calls = serve({ 'POST /cards/1/move': {} })
    const page = open({ cards: [due(1, 'Shelves', '2026-06-10')], steps: [due(7, 'Cut', '2026-06-10', { card: 'Shelves', card_id: 1 }), due(8, 'Other', '2026-06-10', { card: 'x', card_id: 2 })] })
    await tick(page)
    expect(groups(page)).toEqual([['Due today', ['Other']]])
    toast.undo()
    await flushPromises()
    expect(groups(page)[0][1].sort()).toEqual(['Cut', 'Other', 'Shelves'])
    expect(calls.map((c) => c.body)).toEqual([{ list_id: 13, position: 0 }, { list_id: 11, position: 2 }])
  })

  it('shows the next of a repeating card, and takes it away again on undo', async () => {
    const answers = [{ added: { id: 2, title: 'Bins', due_on: '2026-06-17' } }, { removed: 2 }]
    serve({ 'POST /cards/1/move': () => answers.shift() })
    const page = open({ cards: [due(1, 'Bins', '2026-06-10')] })
    await tick(page)
    expect(groups(page)).toEqual([['Next 7 days', ['Bins']]])
    expect(toast.text).toBe('Done. Next one is due Jun 17')
    toast.undo()
    await flushPromises()
    expect(groups(page)).toEqual([['Due today', ['Bins']]])
  })

  it('brings a card back when finishing it fails', async () => {
    serve({ 'PATCH /checklist_items/7': refuse('Gone') })
    const page = open({ steps: [due(7, 'Cut', '2026-06-10', { card: 'Shelves', card_id: 1 })] })
    await tick(page)
    expect(groups(page)).toEqual([['Due today', ['Cut']]])
    expect(toast.text).toBe('Gone')
  })
})
