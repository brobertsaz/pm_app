<template>
  <header class="page-head bar">
    <h1>{{ title }}</h1>
    <a class="btn" :href="`?month=${monthFrom(-1)}`">Previous</a>
    <a class="btn" href="?">This month</a>
    <a class="btn" :href="`?month=${monthFrom(1)}`">Next</a>
  </header>

  <div class="weekdays" aria-hidden="true"><span v-for="day in days.slice(0, 7)" :key="day">{{ name(day, { weekday: 'short' }) }}</span></div>
  <ol ref="grid" class="days">
    <li v-for="day in days" :key="day" class="day" :class="{ other: day.slice(0, 7) !== month.slice(0, 7), today: day === today, bare: !on(day).length }">
      <h2 :aria-label="name(day, { weekday: 'long', month: 'long', day: 'numeric' })"><span class="long">{{ name(day, { weekday: 'long', month: 'short', day: 'numeric' }) }}</span><span class="short">{{ Number(day.slice(8)) }}</span></h2>
      <ul :data-day="day">
        <li v-for="item in on(day)" :key="item.kind + item.id" class="entry" :class="[`tint-${boardOf(item).color}`, { finished: item.done }]" :title="`${item.card ? `Step in ${item.card}` : 'Card'}, ${boardOf(item).name}`">
          <a :href="`/boards/${item.board_id}?card=${item.card_id}`" draggable="false"><Icon v-if="item.done || item.kind === 'step'" :name="item.done ? 'check' : 'text'" />{{ item.title }}</a>
        </li>
      </ul>
    </li>
  </ol>
  <p v-if="!items.length" class="muted">Nothing is due this month. Cards and checklist steps appear on their due date.</p>
  <Toast />
</template>

<script setup>
import { onMounted, onUnmounted, ref } from 'vue'
import Sortable from 'sortablejs'
import api from '../lib/api'
import { formatDay, parseDay, toDay } from '../lib/dates'
import { showToast } from '../lib/toast'
import Icon from './Icon.vue'
import Toast from './Toast.vue'

const props = defineProps({
  month: { type: String, required: true }, from: { type: String, required: true }, to: { type: String, required: true },
  items: { type: Array, required: true }, boards: { type: Array, required: true }
})

const items = ref(props.items)
const grid = ref(null)
const today = toDay(new Date())
const title = parseDay(props.month).toLocaleDateString('en-US', { month: 'long', year: 'numeric' })
const name = (day, format) => parseDay(day).toLocaleDateString('en-US', format)
const boardOf = (item) => props.boards.find((b) => b.id === item.board_id)
const on = (day) => items.value.filter((i) => i.due_on === day)

const monthFrom = (step) => {
  const date = parseDay(props.month)
  date.setMonth(date.getMonth() + step)
  return toDay(date).slice(0, 7)
}

const days = []
for (const date = parseDay(props.from); toDay(date) <= props.to; date.setDate(date.getDate() + 1)) days.push(toDay(date))

const setDay = (item, due_on) => {
  item.due_on = due_on
  return item.kind === 'card' ? api('PATCH', `/cards/${item.id}`, { card: { due_on } }) : api('PATCH', `/checklist_items/${item.id}`, { checklist_item: { due_on } })
}
const reschedule = async (item, day) => {
  const before = item.due_on
  try {
    await setDay(item, day)
    showToast(`Moved to ${formatDay(day)}`, () => setDay(item, before).catch((error) => { item.due_on = day; showToast(error.message) }))
  } catch (error) {
    item.due_on = before
    showToast(error.message)
  }
}

let sortables = []
onMounted(() => {
  sortables = [...grid.value.querySelectorAll('[data-day]')].map((el) => Sortable.create(el, {
    group: 'days', sort: false, delay: 180, delayOnTouchOnly: true, ghostClass: 'drag-slot',
    onEnd: ({ item: node, from, to, oldIndex }) => {
      // Vue draws the change, so the element itself goes back first
      node.remove()
      from.insertBefore(node, from.children[oldIndex] || null)
      if (from !== to) reschedule(on(from.dataset.day)[oldIndex], to.dataset.day)
    }
  }))
})
onUnmounted(() => sortables.forEach((sortable) => sortable.destroy()))
</script>

<style scoped>
.bar { display: flex; flex-wrap: wrap; align-items: center; gap: 8px; }
.bar h1 { flex: 1; }
.weekdays, .days { display: grid; grid-template-columns: repeat(7, minmax(0, 1fr)); gap: 1px; }
.weekdays span { padding: 0 8px 6px; color: var(--muted); font-size: 0.875rem; }
.days { margin: 0 0 16px; padding: 0; overflow: clip; border: 1px solid var(--rule); border-radius: var(--radius); background: var(--rule); list-style: none; }
.day { display: flex; flex-direction: column; min-height: 112px; padding: 6px; background: var(--surface); }
.day.other { background: var(--sunken); }
.day h2 { width: fit-content; min-width: 26px; margin-bottom: 4px; padding: 2px 6px; border-radius: 6px; font: 500 0.875rem var(--font-body); letter-spacing: 0; text-align: center; }
.day.other h2 { color: var(--muted); }
.day.today h2 { background: var(--accent); color: var(--accent-ink); }
.long { display: none; }
.day ul { flex: 1; display: flex; flex-direction: column; gap: 4px; }
.entry { border-radius: 6px; background: var(--tint); color: var(--on-tint); font-size: 0.875rem; line-height: 1.3; cursor: grab; }
.entry a { display: -webkit-box; padding: 4px 7px; overflow: hidden; -webkit-box-orient: vertical; -webkit-line-clamp: 3; text-decoration: none; overflow-wrap: anywhere; }
.entry a:hover { text-decoration: underline; }
.entry svg { width: 13px; height: 13px; margin-right: 3px; vertical-align: -2px; }
.entry.finished { background: color-mix(in oklab, var(--tint) 24%, var(--surface)); color: color-mix(in oklab, var(--ink) 80%, var(--surface)); }
.entry.finished a { text-decoration: line-through; }
.drag-slot { opacity: 0.45; }
@media (max-width: 760px) {
  .bar h1 { flex-basis: 100%; }
  .weekdays, .day.bare:not(.today), .day.other { display: none; }
  .days { grid-template-columns: minmax(0, 1fr); }
  .day { min-height: 0; padding: 10px; }
  .long { display: inline; }
  .short { display: none; }
}
</style>
