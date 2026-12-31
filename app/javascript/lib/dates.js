// Rails sends dates as "2026-12-30". new Date() would read that as UTC midnight,
// which is the previous day anywhere west of Greenwich.
export function parseDay(day) {
  const [year, month, date] = day.split('-').map(Number)
  return new Date(year, month - 1, date)
}

export function toDay(date) {
  const pad = (n) => String(n).padStart(2, '0')
  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}`
}

export function daysBetween(from, to) {
  // Rounded because a daylight-saving change makes one day 23 or 25 hours
  return Math.round((parseDay(to) - parseDay(from)) / 86400000)
}

export const daysUntil = (day) => daysBetween(toDay(new Date()), day)

export function formatDay(day) {
  const date = parseDay(day)
  const sameYear = date.getFullYear() === new Date().getFullYear()
  return date.toLocaleDateString('en-US', { month: 'short', day: 'numeric', year: sameYear ? undefined : 'numeric' })
}

// Which colour a due date gets. The wording always says the same thing.
export function dueTone(day, done = false) {
  if (done) return 'finished'
  const days = daysUntil(day)
  if (days < 0) return 'late'
  return days < 2 ? 'soon' : null
}

export function dueLabel(day, done = false) {
  const days = daysUntil(day)
  if (done) return formatDay(day)
  if (days < 0) return days === -1 ? '1 day late' : `${-days} days late`
  if (days === 0) return 'Today'
  if (days === 1) return 'Tomorrow'
  if (days < 7) return parseDay(day).toLocaleDateString('en-US', { weekday: 'long' })
  return formatDay(day)
}
