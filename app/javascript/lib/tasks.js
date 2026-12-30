export const STATUSES = ['To Do', 'In Progress', 'Done']
export const PRIORITIES = ['Low', 'Medium', 'High']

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

export function daysUntil(day) {
  // Rounded because a daylight-saving change makes one day 23 or 25 hours
  return Math.round((parseDay(day) - parseDay(toDay(new Date()))) / 86400000)
}

export const isLate = (task) => Boolean(task.due_date) && task.status !== 'Done' && daysUntil(task.due_date) < 0

export function formatDay(day) {
  const date = parseDay(day)
  const sameYear = date.getFullYear() === new Date().getFullYear()
  return date.toLocaleDateString('en-US', { month: 'short', day: 'numeric', year: sameYear ? undefined : 'numeric' })
}

export function dueLabel(task) {
  if (!task.due_date) return ''
  const days = daysUntil(task.due_date)
  if (isLate(task)) return days === -1 ? '1 day late' : `${-days} days late`
  if (task.status === 'Done') return formatDay(task.due_date)
  if (days === 0) return 'Today'
  if (days === 1) return 'Tomorrow'
  if (days < 7) return parseDay(task.due_date).toLocaleDateString('en-US', { weekday: 'long' })
  return formatDay(task.due_date)
}
