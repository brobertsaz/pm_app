<template>
  <v-app>
    <header class="page-head">
      <h1>{{ monthName }}</h1>
      <div class="page-actions">
        <v-select v-model="projectId" :items="projects" item-title="name" item-value="id" label="Project" density="compact" width="220" clearable hide-details />
        <v-btn variant="outlined" height="40" @click="month = firstOfMonth(new Date())">This month</v-btn>
        <v-btn icon="mdi-chevron-left" variant="text" size="40" aria-label="Previous month" @click="step(-1)" />
        <v-btn icon="mdi-chevron-right" variant="text" size="40" aria-label="Next month" @click="step(1)" />
      </div>
    </header>

    <div v-if="failed" class="panel load-error" role="alert">
      The calendar didn't load. <button class="link-button" @click="load">Try again</button>
    </div>

    <template v-else>
      <div class="weekdays" aria-hidden="true"><span v-for="name in WEEKDAYS" :key="name">{{ name }}</span></div>
      <div class="days">
        <div v-for="day in days" :key="day.key" class="day" :class="{ outside: day.outside, today: day.key === today, bare: !day.events.length }">
          <button class="number" :disabled="!projects.length" :aria-label="`Add a task on ${day.label}`" @click="openTask({ due_date: day.key, project_id: projectId })">
            <span class="weekday">{{ day.weekday }}</span> {{ day.number }}
          </button>
          <template v-for="event in day.events" :key="event.id">
            <a v-if="event.extendedProps.type === 'project'" class="event deadline" :href="`/projects/${event.extendedProps.projectId}`">{{ event.title }}</a>
            <button v-else class="event" :class="{ done: event.extendedProps.status === 'Done', late: isLate(toTask(event)) }" :title="event.extendedProps.projectName" @click="openTask(toTask(event))">{{ event.title }}</button>
          </template>
        </div>
      </div>
      <p class="hint muted">Click a day's number to add a task. Outlined entries are project deadlines.</p>
      <p v-if="loaded && !events.length" class="none muted">Nothing is due this month.</p>
    </template>

    <TaskDialog v-model="dialog" :task="selected" :projects="projects" @changed="load" />
  </v-app>
</template>

<script setup>
import { computed, onMounted, ref, watch } from 'vue'
import api from '../lib/api'
import { isLate, toDay } from '../lib/tasks'
import TaskDialog from './TaskDialog.vue'

const WEEKDAYS = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat']
const firstOfMonth = (date) => new Date(date.getFullYear(), date.getMonth(), 1)

const month = ref(firstOfMonth(new Date()))
const projectId = ref(null)
const projects = ref([])
const events = ref([])
const loaded = ref(false)
const failed = ref(false)
const dialog = ref(false)
const selected = ref({})
const today = toDay(new Date())

const monthName = computed(() => month.value.toLocaleDateString('en-US', { month: 'long', year: 'numeric' }))

// Whole weeks covering the month, Sunday first
const days = computed(() => {
  const year = month.value.getFullYear()
  const index = month.value.getMonth()
  const lead = month.value.getDay()
  const length = Math.ceil((lead + new Date(year, index + 1, 0).getDate()) / 7) * 7

  return Array.from({ length }, (_, i) => {
    const date = new Date(year, index, 1 - lead + i)
    const key = toDay(date)
    return {
      key,
      number: date.getDate(),
      weekday: WEEKDAYS[date.getDay()],
      label: date.toLocaleDateString('en-US', { month: 'long', day: 'numeric' }),
      outside: date.getMonth() !== index,
      events: events.value.filter((e) => e.start === key)
    }
  })
})

const toTask = ({ id, title, start, extendedProps: p }) => ({
  id: Number(id.split('-')[1]), title, due_date: start, status: p.status, priority: p.priority, description: p.description, project_id: p.projectId
})

const step = (by) => { month.value = new Date(month.value.getFullYear(), month.value.getMonth() + by, 1) }

const openTask = (task) => {
  selected.value = task
  dialog.value = true
}

let latest = 0
const load = async () => {
  const request = ++latest
  try {
    const params = { start: days.value[0].key, end: days.value.at(-1).key, project_id: projectId.value || undefined }
    const { data } = await api.get('/api/v1/calendar/events', { params })
    if (request !== latest) return // a newer month was asked for meanwhile
    events.value = data.events
    failed.value = false
    loaded.value = true
  } catch {
    if (request === latest) failed.value = true
  }
}

watch([month, projectId], load)
onMounted(async () => {
  load()
  try {
    projects.value = (await api.get('/api/v1/projects')).data
  } catch {
    failed.value = true
  }
})
</script>

<style scoped>
.weekdays, .days { display: grid; grid-template-columns: repeat(7, minmax(0, 1fr)); }
.weekdays span { padding: 0 8px 8px; color: var(--muted); font-size: 0.875rem; font-weight: 500; }
.days { gap: 1px; border: 1px solid var(--rule); border-radius: var(--radius); background: var(--rule); overflow: hidden; }
.day { display: flex; flex-direction: column; gap: 4px; min-height: 112px; padding: 6px; background: var(--surface); }
.outside { background: var(--sunken); }
.outside .number { color: var(--muted); }
.number { align-self: flex-start; min-width: 28px; height: 28px; padding: 0 6px; border: 0; border-radius: 999px; background: none; font-size: 0.9375rem; font-variant-numeric: tabular-nums; cursor: pointer; }
.number:hover { background: var(--accent-soft); }
.today .number { background: var(--accent); color: var(--accent-ink); font-weight: 500; }
.weekday { display: none; }
.event { display: block; width: 100%; padding: 3px 8px; border: 1px solid transparent; border-radius: 6px; background: var(--accent-soft); font-size: 0.875rem; line-height: 1.35; text-align: left; text-decoration: none; overflow-wrap: anywhere; cursor: pointer; }
.event:hover { text-decoration: underline; }
.event.late { background: color-mix(in oklab, var(--error) 14%, var(--surface)); }
.event.done { background: none; color: var(--muted); text-decoration: line-through; }
.deadline { border-color: var(--accent); background: none; }
.hint, .none { margin-top: 12px; font-size: 0.9375rem; }
@media (max-width: 760px) {
  .weekdays, .bare:not(.today) { display: none; }
  .days { grid-template-columns: minmax(0, 1fr); }
  .day { min-height: 0; }
  .weekday { display: inline; }
}
</style>
