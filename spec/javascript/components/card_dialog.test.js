import { flushPromises } from '@vue/test-utils'
import { describe, expect, it } from 'vitest'
import CardDialog from '../../../app/javascript/components/CardDialog.vue'
import { toast } from '../../../app/javascript/lib/toast'
import { board, card, details, list, refuse, requests, serve, show } from '../helpers'

const open = (routes = {}, { ready = {}, face = {}, ...more } = {}) => {
  const other = card('Order wood')
  const lists = [list('To do', [card('Shelves', face), other]), list('Done', [card('Measure')], { done: true })]
  const props = board(lists, { labels: [{ id: 7, name: 'Urgent', color: 'rose' }], ...more })
  const [mine] = props.lists[0].cards
  const calls = serve(Object.fromEntries(Object.entries(routes).map(([route, answer]) => [route.replace(':id', mine.id), answer])))
  const page = show(CardDialog, { card: mine, list: props.lists[0], board: props, ready: ready instanceof Promise ? ready : details(mine, ready) })
  return { page, calls, mine, other, board: props }
}
const type = async (page, selector, value) => {
  await page.find(selector).setValue(value)
  await page.find(selector).trigger('blur')
  await flushPromises()
}
const step = (id, title, done = false) => ({ id, title, done, due_on: null })

describe('writing', () => {
  it('saves the title and description on leaving them, only when changed', async () => {
    const { page, calls, mine } = open({ 'PATCH /cards/:id': ({ card: changes }) => changes })
    await type(page, '#card-title', '   ')
    expect(page.find('#card-title').element.value).toBe('Shelves')
    await type(page, '#card-title', ' Oak shelves ')
    await type(page, '#card-description', 'Two of them')
    await page.press('Close')
    expect(calls.map((c) => c.body)).toEqual([{ card: { title: 'Oak shelves' } }, { card: { description: 'Two of them' } }])
    expect(mine.title).toBe('Oak shelves')
  })

  it('tries the description again after a failure', async () => {
    const answers = [refuse('Offline'), {}]
    const { page, calls } = open({ 'PATCH /cards/:id': () => answers.shift() })
    await type(page, '#card-description', 'Two')
    expect(toast.text).toBe('Offline')
    await page.press('Close')
    expect(calls).toHaveLength(2)
  })

  it('offers another try when the card doesn’t load, and can’t be written in until it does', async () => {
    const { page } = open({ 'GET /cards/:id': details(card('Shelves'), { description: 'Oak' }) }, { ready: Promise.reject(new Error('You seem to be offline')) })
    await flushPromises()
    expect(page.find('#card-description').element.disabled).toBe(true)
    expect(page.find('[role=alert]').text()).toContain('You seem to be offline')
    await page.press('Try again')
    expect(page.find('#card-description').element.value).toBe('Oak')
  })
})

describe('someone else’s changes', () => {
  const change = async (page, description) => {
    page.vm.catchUp(details(card('Shelves'), { description }))
    await flushPromises()
  }

  it('replace what isn’t being written, and never what is', async () => {
    const { page, calls } = open({ 'PATCH /cards/:id': {} }, { ready: { description: 'Old' } })
    await change(page, 'Theirs')
    expect(page.find('#card-description').element.value).toBe('Theirs')
    await page.find('#card-description').setValue('Mine')
    await change(page, 'Theirs too')
    expect(page.find('#card-description').element.value).toBe('Mine')
    await page.press('Use theirs')
    expect(page.find('#card-description').element.value).toBe('Theirs too')
    expect(page.button('Use theirs')).toBeUndefined()
    expect(calls).toEqual([])
  })

  it('say nothing when both wrote the same', async () => {
    const { page } = open({}, { ready: { description: 'Old' } })
    await page.find('#card-description').setValue('Same')
    await change(page, 'Same')
    expect(page.button('Use theirs')).toBeUndefined()
  })
})

describe('what is on a card', () => {
  it('sets dates, repeats, people and labels', async () => {
    const { page, calls } = open({ 'PATCH /cards/:id': ({ card: changes }) => changes })
    await page.find('[type=date]').setValue('2026-07-01')
    await flushPromises()
    await page.findAll('.row select')[1].setValue('weekly')
    await page.find('.people [type=checkbox]').trigger('change')
    await flushPromises()
    await page.findAll('.labels')[1].find('[type=checkbox]').trigger('change')
    await flushPromises()
    await page.findAll('.labels')[1].find('[type=checkbox]').trigger('change')
    await page.find('[type=date]').setValue('')
    await flushPromises()
    expect(calls.map((c) => c.body.card)).toEqual([{ due_on: '2026-07-01' }, { repeats: 'weekly' }, { person_ids: [1] }, { label_ids: [7] }, { label_ids: [] }, { due_on: null }])
  })

  it('puts a new label on the card straight away', async () => {
    const { page, calls, board: data } = open({ 'POST /boards/1/labels': { id: 8, name: 'Wood', color: 'teal' }, 'PATCH /cards/:id': ({ card: changes }) => changes })
    await page.press('New label')
    await page.field('Label name').setValue('Wood')
    await page.find('.new-label').trigger('submit')
    await flushPromises()
    expect(data.labels.map((l) => l.name)).toEqual(['Urgent', 'Wood'])
    expect(calls.at(-1).body).toEqual({ card: { label_ids: [8] } })
  })

  it('counts steps on the card as they are ticked, and takes a tick back if it isn’t saved', async () => {
    const answers = [{}, refuse('No')]
    const { page, mine } = open({ 'PATCH /checklist_items/1': () => answers.shift(), 'POST /cards/:id/checklist_items': step(2, 'Sand') }, { ready: { checklist_items: [step(1, 'Cut')] } })
    await page.field('New checklist step').setValue('Sand')
    await page.field('New checklist step').element.form.dispatchEvent(new Event('submit'))
    await flushPromises()
    const tick = async () => { await page.find('.item [type=checkbox]').trigger('change'); await flushPromises() }
    await tick()
    expect([mine.checked, mine.checklist]).toEqual([1, 2])
    await tick()
    expect(mine.checked).toBe(1)
    expect(toast.text).toBe('No')
  })

  it('removes a step, and brings it back as it was', async () => {
    const { page, calls, mine } = open({ 'DELETE /checklist_items/1': null, 'POST /cards/:id/checklist_items': step(5, 'Cut', true) }, { ready: { checklist_items: [step(1, 'Cut', true)] } })
    await page.press('Remove Cut')
    expect(mine.checklist).toBe(0)
    toast.undo()
    await flushPromises()
    expect(calls.at(-1).body).toEqual({ checklist_item: { title: 'Cut', done: true, due_on: null } })
    expect(mine.checklist).toBe(1)
  })

  it('waits only on unfinished cards of this board', async () => {
    const blockers = { 'POST /cards/:id/blocks': ({ blocker_id }) => ({ blocker_ids: [blocker_id], blockers: [{ id: blocker_id, title: 'Order wood' }] }) }
    const { page, mine, other } = open(blockers)
    const choice = page.field('Add a card that has to finish first')
    expect(choice.findAll('option').slice(1).map((o) => o.text())).toEqual(['Order wood'])
    await choice.setValue(other.id)
    await flushPromises()
    expect(mine.blocker_ids).toEqual([other.id])
    expect(page.button('Stop waiting on Order wood')).toBeDefined()
  })

  it('deletes only your own comments, after asking', async () => {
    const said = (id, user_id, body) => ({ id, user_id, body, author: 'x', created_at: '2026-06-01T10:00:00Z' })
    const { page, calls, mine } = open({ 'DELETE /comments/1': null, 'POST /cards/:id/comments': said(3, 1, 'New') }, { ready: { comment_list: [said(1, 1, 'Mine'), said(2, 2, 'Theirs')] } })
    expect(page.findAll('[aria-label="Delete comment"]')).toHaveLength(1)
    await page.press('Delete comment')
    await page.press('Keep')
    expect(calls).toEqual([])
    await page.press('Delete comment')
    await page.press('Delete for good')
    await page.field('New comment').setValue('New')
    await page.field('New comment').element.form.dispatchEvent(new Event('submit'))
    await flushPromises()
    expect(page.findAll('.comment .text').map((c) => c.text())).toEqual(['New', 'Theirs'])
    expect(mine.comments).toBe(2)
  })

  it('uploads files one by one, keeping those that made it', async () => {
    const answers = [{ id: 1, name: 'a.png', size: 2_500_000, image: true }, refuse('Too big')]
    const { page, calls, mine } = open({ 'POST /cards/:id/files': () => answers.shift() })
    const picker = page.find('.upload input')
    Object.defineProperty(picker.element, 'files', { value: [new File(['a'], 'a.png'), new File(['b'], 'b.zip')] })
    await picker.trigger('change')
    await flushPromises()
    expect(calls.map((c) => c.body.get('file').name)).toEqual(['a.png', 'b.zip'])
    expect(page.text()).toContain('2.4 MB')
    expect(page.find('.pictures img').attributes('alt')).toBe('a.png')
    expect(mine.files).toBe(1)
    expect(toast.text).toBe('Too big')
    expect(picker.element.disabled).toBe(false)
  })
})

it('saves what is being written before archiving', async () => {
  const { page, calls } = open({ 'PATCH /cards/:id': {}, 'POST /cards/:id/archive': null })
  await page.find('#card-description').setValue('Last note')
  await page.press('Archive card')
  expect(requests(calls).map((r) => r.replace(/\d+/, 'n'))).toEqual(['PATCH /cards/n', 'POST /cards/n/archive'])
  expect(page.emitted('archived')).toHaveLength(1)
})

it('offers an archived card only the way back', async () => {
  const { page } = open({ 'POST /cards/:id/restore': null }, { face: { archived: true } })
  expect(page.button('Archive card')).toBeUndefined()
  expect(page.button('Mark done')).toBeUndefined()
  await page.press('Put back on the board')
  expect(page.emitted('restored')).toHaveLength(1)
})

describe('mentioning', () => {
  const people = [{ id: 1, name: 'Olive Oak' }, { id: 2, name: 'Max Smith' }, { id: 3, name: 'Mia' }]
  const names = (page) => page.findAll('.mentions button').map((b) => b.text())

  it('offers others on the board after an @, and writes the chosen name', async () => {
    const { page } = open({}, { people })
    const box = page.field('New comment')
    await box.setValue('mail a@m')
    expect(names(page)).toEqual([])
    await box.setValue('Hey @')
    expect(names(page)).toEqual(['Max Smith', 'Mia'])
    await box.setValue('Hey @ma')
    expect(names(page)).toEqual(['Max Smith'])
    await page.press('Max Smith')
    expect(box.element.value).toBe('Hey @Max Smith ')
    expect(names(page)).toEqual([])
  })
})
