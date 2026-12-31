import { flushPromises } from '@vue/test-utils'
import Sortable from 'sortablejs'
import { beforeEach, describe, expect, it, vi } from 'vitest'
import ArchiveDialog from '../../../app/javascript/components/ArchiveDialog.vue'
import BoardSettings from '../../../app/javascript/components/BoardSettings.vue'
import Boards from '../../../app/javascript/components/Boards.vue'
import Calendar from '../../../app/javascript/components/Calendar.vue'
import Menu from '../../../app/javascript/components/Menu.vue'
import People from '../../../app/javascript/components/People.vue'
import PeopleDialog from '../../../app/javascript/components/PeopleDialog.vue'
import TrelloDialog from '../../../app/javascript/components/TrelloDialog.vue'
import { toast } from '../../../app/javascript/lib/toast'
import { board, card, list, refuse, requests, serve, show } from '../helpers'

describe('Calendar', () => {
  const props = () => ({
    month: '2026-06-01', from: '2026-05-31', to: '2026-07-04', boards: [{ id: 1, name: 'Home', color: 'green' }],
    items: [{ kind: 'card', id: 1, card_id: 1, board_id: 1, title: 'Paint', due_on: '2026-06-10' }, { kind: 'step', id: 1, card_id: 2, card: 'Shelves', board_id: 1, title: 'Cut', due_on: '2026-06-10' }]
  })
  const on = (page, day) => page.findAll(`[data-day="${day}"] a`).map((a) => a.text())
  // As if the browser had dropped the entry at `index` on another day
  const drag = async (page, index, to) => {
    const from = page.find('[data-day="2026-06-10"]').element
    const item = from.children[index]
    page.find(`[data-day="${to}"]`).element.append(item)
    Sortable.get(from).options.onEnd({ item, from, to: page.find(`[data-day="${to}"]`).element, oldIndex: index })
    await flushPromises()
  }

  it('lays out whole weeks, with the months either side', () => {
    const page = show(Calendar, props())
    expect(page.findAll('.day')).toHaveLength(35)
    expect(page.findAll('.day.other')).toHaveLength(5)
    expect(page.findAll('header a').map((a) => a.attributes('href'))).toEqual(['?month=2026-05', '?', '?month=2026-07'])
    expect(on(page, '2026-06-10')).toEqual(['Paint', 'Cut'])
  })

  it('moves a card or a step to another day, and back', async () => {
    const calls = serve({ 'PATCH /cards/1': {}, 'PATCH /checklist_items/1': {} })
    const page = show(Calendar, props())
    await drag(page, 1, '2026-06-12')
    expect([on(page, '2026-06-10'), on(page, '2026-06-12')]).toEqual([['Paint'], ['Cut']])
    expect(calls[0]).toMatchObject({ request: 'PATCH /checklist_items/1', body: { checklist_item: { due_on: '2026-06-12' } } })
    toast.undo()
    await flushPromises()
    expect(on(page, '2026-06-10')).toEqual(['Paint', 'Cut'])
    await drag(page, 0, '2026-07-01')
    expect(requests(calls).at(-1)).toBe('PATCH /cards/1')
  })

  it('puts it back when the server refuses', async () => {
    serve({ 'PATCH /cards/1': refuse('No') })
    const page = show(Calendar, props())
    await drag(page, 0, '2026-06-12')
    expect(on(page, '2026-06-10')).toContain('Paint')
    expect(toast.text).toBe('No')
  })
})

describe('leaving the page', () => {
  // jsdom can't navigate, so the address is replaced by one that only remembers where it was sent
  beforeEach(() => vi.stubGlobal('window', Object.create(window, { location: { value: { href: '' } } })))

  it('makes a board and opens it', async () => {
    const calls = serve({ 'POST /boards': { id: 9 } })
    const page = show(Boards, { boards: [{ id: 1, name: 'Home', color: 'green', open: 1, people: 2 }] })
    expect(page.text()).toContain('1 open card, 2 people')
    await page.find('#new-board').setValue(' Shop ')
    await page.find('[value="teal"]').trigger('change')
    await page.find('form').trigger('submit')
    await flushPromises()
    expect(calls[0].body).toEqual({ board: { name: 'Shop', color: 'teal' } })
    expect(window.location.href).toBe('/boards/9')
  })

  it('imports a Trello file, and says why when it can’t', async () => {
    const answers = [refuse('Not a Trello export'), { id: 4 }]
    const calls = serve({ 'POST /trello_imports': () => answers.shift() })
    const page = show(Boards, { boards: [] })
    const picker = page.find('[type=file]')
    Object.defineProperty(picker.element, 'files', { get: () => [new File(['{}'], 'board.json')] })
    Object.defineProperty(picker.element, 'value', { set: () => {}, get: () => '' })
    await picker.trigger('change')
    await flushPromises()
    expect(toast.text).toBe('Not a Trello export')
    expect(page.button('Import from Trello').attributes('disabled')).toBeUndefined()
    await picker.trigger('change')
    await flushPromises()
    expect(calls[1].body.get('file').name).toBe('board.json')
    expect(window.location.href).toBe('/boards/4?trello=1')
  })
})

describe('ArchiveDialog', () => {
  const archive = { lists: [{ id: 1, name: 'Old ideas', cards: 1 }], cards: [{ id: 2, title: 'Paint door' }, { id: 3, title: 'Paint fence' }] }
  const open = async (routes) => {
    const calls = serve({ 'GET /boards/1/archive': archive, ...routes })
    const page = show(ArchiveDialog, { boardId: 1 })
    await flushPromises()
    return [page, calls]
  }
  const visible = (page) => page.findAll('section').filter((s) => s.isVisible()).flatMap((s) => s.findAll('li').map((li) => li.find('a, span').text()))

  it('finds by every word, in any order', async () => {
    const [page] = await open()
    expect(visible(page)).toEqual(['Old ideas (1 card)', 'Paint door', 'Paint fence'])
    await page.field('Find in the archive').setValue('door PAINT')
    expect(visible(page)).toEqual(['Paint door'])
    await page.field('Find in the archive').setValue('zebra')
    expect(page.text()).toContain('Nothing here by that name')
  })

  it('restores and opens', async () => {
    const [page, calls] = await open({ 'POST /lists/1/restore': null })
    await page.press('Restore')
    expect(requests(calls)).toEqual(['GET /boards/1/archive', 'POST /lists/1/restore', 'GET /boards/1/archive'])
    expect(page.emitted('restored')).toHaveLength(1)
    await page.find('a').trigger('click')
    expect(page.emitted('open')).toEqual([[2]])
  })

  it('asks before deleting for good, and shows what went wrong', async () => {
    const [page, calls] = await open({ 'DELETE /lists/1': refuse('Not yours') })
    await page.press('Delete')
    await page.press('Keep')
    expect(requests(calls, 'DELETE')).toEqual([])
    await page.press('Delete')
    await page.press('Delete for good')
    expect(page.find('[role=alert]').text()).toBe('Not yours')
  })
})

describe('BoardSettings', () => {
  const labels = () => [{ id: 3, name: 'Urgent', color: 'rose' }]
  // As the board page does it: the settings change the page's own board
  const open = (more, routes) => [show(BoardSettings, { board: board([], { labels: labels(), ...more }) }), serve(routes)]

  it('saves a new name on the way out, and ignores an empty one', async () => {
    const [page, calls] = open({}, { 'PATCH /boards/1': {} })
    await page.find('label input').setValue('  ')
    await page.press('Close')
    expect(calls).toEqual([])
    await page.find('label input').setValue('Garden')
    await page.press('Close')
    expect(calls[0].body).toEqual({ board: { name: 'Garden' } })
  })

  it('renames, recolours and deletes labels', async () => {
    const [page, calls] = open({}, { 'PATCH /labels/3': ({ label }) => ({ id: 3, name: 'Urgent', color: 'rose', ...label }), 'DELETE /labels/3': null })
    await page.field('Name of label Urgent').setValue('Now')
    await flushPromises()
    await page.find('li [value="blue"]').trigger('change')
    await flushPromises()
    expect(calls.map((c) => c.body)).toEqual([{ label: { name: 'Now' } }, { label: { color: 'blue' } }])
    await page.find('li .icon-btn').trigger('click')
    await flushPromises()
    expect(requests(calls).at(-1)).toBe('DELETE /labels/3')
  })

  it('starts and stops posting new cards to a Slack channel, and says when it can’t', async () => {
    expect(open({}, {})[0].text()).not.toContain('Slack')
    const answers = [refuse('Slack can’t post there.'), { channel: 'projects' }]
    const [page, calls] = open({ slack: { channel: null } }, { 'PATCH /boards/1/slack_channel': () => answers.shift(), 'DELETE /boards/1/slack_channel': null })
    await page.find('.slack input').setValue('#projects')
    await page.find('.slack').trigger('submit')
    await flushPromises()
    expect(toast.text).toBe('Slack can’t post there.')
    await page.find('.slack').trigger('submit')
    await flushPromises()
    expect(calls[1].body).toEqual({ channel: '#projects' })
    expect(page.text()).toContain('New cards are posted to #projects')
    await page.press('Stop posting')
    expect(requests(calls).at(-1)).toBe('DELETE /boards/1/slack_channel')
    expect(page.find('.slack input').element.value).toBe('')
  })

  it('lets only the owner delete the board, after asking', async () => {
    expect(open({ me: 2 }, {})[0].button('Delete board')).toBeUndefined()
    const [page, calls] = open({}, { 'DELETE /boards/1': refuse('No') })
    await page.press('Delete board')
    await page.press('Keep it')
    expect(calls).toEqual([])
    await page.press('Delete board')
    await page.press('Delete Kitchen')
    expect(toast.text).toBe('No')
  })
})

describe('PeopleDialog', () => {
  const people = () => [{ id: 1, name: 'Olive' }, { id: 2, name: 'Max' }]
  const invite = { url: 'https://example.com/join/abc', until: '2026-06-10T12:00:00Z' }

  it('makes, copies and turns off an invite link', async () => {
    const calls = serve({ 'POST /boards/1/invite': invite, 'DELETE /boards/1/invite': null })
    const page = show(PeopleDialog, { board: board([], { people: people() }) })
    await page.press('Make an invite link')
    expect(page.field('Invite link').element.value).toBe(invite.url)
    const writeText = vi.fn()
    vi.stubGlobal('navigator', { clipboard: { writeText } })
    await page.press('Copy link')
    expect(writeText).toHaveBeenCalledWith(invite.url)
    writeText.mockRejectedValue(new Error('not allowed'))
    await page.press('Copy link')
    expect(document.activeElement).toBe(page.field('Invite link').element)
    expect(toast.text).toContain('to copy')
    await page.press('Turn off link')
    expect(page.button('Make an invite link')).toBeDefined()
    expect(calls).toHaveLength(2)
  })

  it('emails an invite when the server can, and says when it didn’t go', async () => {
    const calls = serve({ 'POST /boards/1/invite/email': ({ email }) => (email === 'new@example.com' ? invite : refuse('That couldn’t be sent.')) })
    const page = show(PeopleDialog, { board: board([], { people: people(), emails: true }) })
    const send = async (address) => {
      await page.field('Their email address').setValue(address)
      await page.find('form').trigger('submit')
      await flushPromises()
    }
    await send('gone@example.com')
    expect(toast.text).toBe('That couldn’t be sent.')
    expect(page.field('Their email address').element.value).toBe('gone@example.com')
    await send('new@example.com')
    expect(toast.text).toBe('Invite sent to new@example.com')
    expect(page.field('Their email address').element.value).toBe('')
    expect(page.field('Invite link').element.value).toBe(invite.url)
    expect(calls).toHaveLength(2)
  })

  it('offers no email when the server can’t send any', () => {
    expect(show(PeopleDialog, { board: board([], { people: people() }) }).field('Their email address').exists()).toBe(false)
  })

  it('takes someone off the board and its cards, after asking', async () => {
    const calls = serve({ 'DELETE /boards/1/people/2': null })
    const theirs = card('Paint', { person_ids: [1, 2] })
    const props = { board: board([list('To do', [theirs])], { people: people(), invite }) }
    const page = show(PeopleDialog, props)
    await page.press('Remove Max')
    expect(page.text()).toContain('The invite link stops working')
    expect(calls).toEqual([])
    await page.press('Remove')
    expect(page.text()).not.toContain('Max')
    expect(page.props('board').lists[0].cards[0].person_ids).toEqual([1])
    expect(page.props('board').invite).toBeNull()
  })

  it('offers members only to leave, and to change their own name', async () => {
    const calls = serve({ 'PATCH /profile': {} })
    const page = show(PeopleDialog, { board: board([], { people: people(), me: 2 }) })
    expect(page.button('Leave')).toBeDefined()
    expect(page.button('Remove Olive')).toBeUndefined()
    expect(page.text()).not.toContain('Invite people')
    await page.field('Your name').setValue('Maxine')
    await page.press('Close')
    expect(calls[0].body).toEqual({ user: { name: 'Maxine' } })
  })
})

describe('TrelloDialog', () => {
  const open = (trello, routes) => {
    const calls = serve(routes)
    return [show(TrelloDialog, { board: board([], { trello }) }), calls]
  }

  it('sends the key and token once, forgets them, and follows along', async () => {
    vi.useFakeTimers({ toFake: ['setTimeout', 'clearTimeout'] })
    const progress = [{ state: 'running', total: 4, done: 1, files: 1 }, { state: 'done', total: 4, done: 4, files: 2, comments: 1, missed: 1 }]
    const [page, calls] = open({ state: 'ready' }, { 'POST /boards/1/trello_download': { state: 'running' }, 'GET /boards/1/trello_download': () => progress.shift() })
    await page.find('#trello-key').setValue('key1')
    expect(new URL(page.findAll('a').find((a) => a.text() === 'Get a token from Trello').attributes('href')).searchParams.get('scope')).toBe('read')
    await page.find('#trello-token').setValue('token1')
    await page.find('form').trigger('submit')
    await vi.advanceTimersByTimeAsync(0)
    expect(calls[0].body).toEqual({ trello_key: 'key1', trello_token: 'token1' })
    expect(page.text()).toContain('Starting.')
    await vi.advanceTimersByTimeAsync(1500)
    expect(page.text()).toContain('Checked 1 of 4 cards. Added 1 file and 0 comments.')
    await vi.advanceTimersByTimeAsync(1500)
    expect(page.text()).toContain('Added 2 files and 1 comment. 1 couldn’t be fetched')
    expect(page.find('#trello-token').element.value).toBe('')
    expect(page.emitted('changed')).toHaveLength(1)
  })

  it('shows a refusal and keeps what was typed', async () => {
    const [page] = open({ state: 'ready' }, { 'POST /boards/1/trello_download': refuse('Trello didn’t accept it') })
    await page.find('#trello-key').setValue('key1')
    await page.find('#trello-token').setValue('token1')
    await page.find('form').trigger('submit')
    await flushPromises()
    expect(page.find('[role=alert]').text()).toBe('Trello didn’t accept it')
    expect(page.find('#trello-key').element.value).toBe('key1')
  })
})

it('People shows initials, and how many more there are', () => {
  const people = ['Olive May Oak', 'max', 'Åsa Öberg', '😀 Smile', 'Fifth', 'Sixth'].map((name, id) => ({ id, name }))
  const page = show(People, { people })
  expect(page.findAll('span span').map((s) => s.text())).toEqual(['OO', 'M', 'ÅÖ', '😀S', '+2'])
  expect(page.attributes('aria-label')).toContain('Sixth')
})

it('Menu closes on a choice, Escape or a press elsewhere, and stays for a press inside', async () => {
  const page = show(Menu, { label: 'Options' }, { slots: { default: '<button>One</button>' } })
  const el = page.element
  const closedBy = async (act) => { el.open = true; await act(); return !el.open }
  expect(await closedBy(() => page.find('button').trigger('click'))).toBe(true)
  expect(await closedBy(() => page.trigger('keydown', { key: 'Escape' }))).toBe(true)
  expect(await closedBy(() => document.body.dispatchEvent(new Event('pointerdown', { bubbles: true })))).toBe(true)
  expect(await closedBy(() => page.find('button').trigger('pointerdown'))).toBe(false)
})
