import { flushPromises } from '@vue/test-utils'
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'
import ProgressDialog from '../../../app/javascript/components/ProgressDialog.vue'
import { board, requests, serve, show } from '../helpers'

describe('ProgressDialog', () => {
  beforeEach(() => vi.useFakeTimers({ toFake: ['Date'], now: new Date(2027, 1, 8, 12) }))
  afterEach(() => vi.useRealTimers())

  const progress = (more) => ({
    uses_points: true, total: 50, finished: 36, left: 14, without_points: 0, target_on: '2027-02-14', target_set_on: '2027-01-04', finish_on: '2027-02-21',
    estimate_from: null, pace_per_week: 7.5, days: [['2027-02-06', 40, 30], ['2027-02-07', 50, 30], ['2027-02-08', 50, 36]],
    growth: { added: 10, dropped: 0, days: 9, cards: [{ id: 7, title: 'Export', on: '2027-02-07', points: 8, was: null }, { id: 8, title: 'Login', on: '2027-02-07', points: 5, was: 3 }] }, ...more
  })
  const open = async (more, routes) => {
    const calls = serve({ 'GET /boards/1/progress': progress(more), ...routes })
    const page = show(ProgressDialog, { board: board([]) })
    await flushPromises()
    return [page, calls]
  }

  it('leads with the date, and what added work did to it', async () => {
    const [page] = await open()
    expect(page.find('.headline').text()).toBe('Done around Feb 21, a week after your Feb 14 target')
    expect(page.text()).toContain('10 points added since the target was set on Jan 4. That pushes the finish back about 9 days: without it, around Feb 12.')
    expect(page.findAll('li').map((li) => li.text())).toEqual(['Export8 points, Feb 7', 'Login3 to 5 points, Feb 7'])
    await page.find('li a').trigger('click')
    expect(page.emitted('open')).toEqual([[7]])
  })

  it.each([
    [{ finish_on: '2027-02-14' }, 'right on your target'],
    [{ finish_on: '2027-02-11' }, '3 days before your Feb 14 target'],
    [{ target_on: null, growth: null }, 'Done around Feb 21'],
    [{ finish_on: null, estimate_from: '2027-02-18' }, 'There will be an estimate from Feb 18'],
    [{ finish_on: null }, 'Nothing was finished in the last four weeks'],
    [{ left: 0, finish_on: null }, 'Everything here is finished'],
    [{ total: 0, left: 0, finish_on: null }, 'No cards to count yet']
  ])('says so when %o', async (more, text) => {
    const [page] = await open(more)
    expect(page.find('.headline').text()).toContain(text)
  })

  it('reads out any day on the chart', async () => {
    const [page] = await open()
    expect(page.find('figcaption').text()).toContain('Feb 8')
    await page.field('Day on the chart').setValue('0')
    expect(page.find('figcaption').text()).toMatch(/Feb 6.*40 in total.*30 finished/)
  })

  it('says how many cards have no points', async () => {
    const [page] = await open({ without_points: 2 })
    expect(page.text()).toContain('about 7.5 a week. 2 cards have no points yet and count as average.')
  })

  it('saves a target and asks again', async () => {
    const [page, calls] = await open({ target_on: null }, { 'PATCH /boards/1': null })
    await page.find('[type=date]').setValue('2027-03-01')
    await flushPromises()
    expect(calls[1].body).toEqual({ board: { target_on: '2027-03-01' } })
    expect(requests(calls)).toEqual(['GET /boards/1/progress', 'PATCH /boards/1', 'GET /boards/1/progress'])
  })
})
