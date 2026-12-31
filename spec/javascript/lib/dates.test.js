import { beforeEach, describe, expect, it, vi } from 'vitest'
import { daysUntil, dueLabel, dueTone, formatDay, parseDay, toDay } from '../../../app/javascript/lib/dates'

describe('dates', () => {
  beforeEach(() => {
    vi.useFakeTimers()
    vi.setSystemTime(new Date(2026, 2, 6, 23, 30)) // late on a Friday, two days before US clocks change
  })

  it('reads a day as that day here, not as midnight in Greenwich', () => {
    expect(parseDay('2026-12-30').getDate()).toBe(30)
    expect(toDay(parseDay('2026-01-05'))).toBe('2026-01-05')
  })

  it('counts days across a clock change', () => {
    expect(daysUntil('2026-03-06')).toBe(0)
    expect(daysUntil('2026-03-09')).toBe(3)
    expect(daysUntil('2026-03-05')).toBe(-1)
  })

  it.each([
    ['2026-03-01', '5 days late', 'late'], ['2026-03-05', '1 day late', 'late'], ['2026-03-06', 'Today', 'soon'], ['2026-03-07', 'Tomorrow', 'soon'],
    ['2026-03-12', 'Thursday', null], ['2026-03-13', 'Mar 13', null], ['2027-03-13', 'Mar 13, 2027', null]
  ])('says %s is "%s"', (day, label, tone) => {
    expect(dueLabel(day)).toBe(label)
    expect(dueTone(day)).toBe(tone)
  })

  it('never calls a finished card late', () => {
    expect(dueLabel('2026-03-01', true)).toBe('Mar 1')
    expect(dueTone('2026-03-01', true)).toBe('finished')
    expect(formatDay('2025-03-01')).toBe('Mar 1, 2025')
  })
})
