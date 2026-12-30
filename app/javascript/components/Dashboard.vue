<template>
  <v-app>
    <header class="page-head">
      <div>
        <h1>Today</h1>
        <p>{{ dateLine }}</p>
      </div>
      <div v-if="projects.length" class="page-actions">
        <a class="button-link" href="/kanban">See as board</a>
        <v-btn color="primary" height="40" prepend-icon="mdi-plus" @click="openTask({})">New task</v-btn>
      </div>
    </header>

    <v-skeleton-loader v-if="loading" type="list-item-two-line@5" color="transparent" />

    <div v-else-if="failed" class="panel load-error" role="alert">
      Your tasks didn't load. <button class="link-button" @click="load">Try again</button>
    </div>

    <section v-else-if="!projects.length" class="panel empty">
      <h2>Start with a project</h2>
      <p>A project is anything with more than one step. Add its tasks and due dates, and this page shows what to do next.</p>
      <v-btn color="primary" height="44" href="/projects/new">Create your first project</v-btn>
    </section>

    <div v-else class="layout">
      <div>
        <section v-if="!openTasks.length" class="panel empty">
          <h2>{{ tasks.length ? 'All done' : 'No tasks yet' }}</h2>
          <p>{{ tasks.length ? 'Every task is finished. Add the next one when it comes up.' : 'Add the first thing that needs doing. Tasks with a due date sort themselves into this list.' }}</p>
          <v-btn color="primary" height="44" @click="openTask({})">Add a task</v-btn>
        </section>

        <section v-for="group in groups" :key="group.name" class="group">
          <h2>{{ group.name }} <span class="muted count">{{ group.tasks.length }}</span></h2>
          <ul class="panel">
            <li v-for="task in group.tasks" :key="task.id">
              <label class="tick">
                <input type="checkbox" :checked="task.status === 'Done'" @change="setStatus(task, 'Done')">
                <span class="visually-hidden">Mark "{{ task.title }}" done</span>
              </label>
              <div class="what">
                <button class="link-button title" @click="openTask(task)">{{ task.title }}</button>
                <a :href="`/projects/${task.project_id}`" class="muted">{{ task.project.name }}</a>
              </div>
              <div class="meta">
                <span v-if="task.status === 'In Progress'" class="tag">In progress</span>
                <span v-if="task.priority === 'High'" class="tag high">High priority</span>
                <span :class="isLate(task) ? 'is-late' : 'muted'">{{ dueLabel(task) }}</span>
              </div>
            </li>
          </ul>
        </section>
      </div>

      <aside>
        <h2><a href="/projects">Projects</a></h2>
        <ul class="project-list">
          <li v-for="project in activeProjects" :key="project.id">
            <a :href="`/projects/${project.id}`">{{ project.name }}</a>
            <span class="muted">{{ progress(project) }}</span>
          </li>
        </ul>
        <a href="/projects/new">New project</a>
      </aside>
    </div>

    <TaskDialog v-model="dialog" :task="selected" :projects="projects" @changed="load" />

    <v-snackbar v-model="notice.show" :timeout="6000">
      {{ notice.text }}
      <template v-if="notice.undo" #actions><v-btn variant="text" @click="notice.undo">Undo</v-btn></template>
    </v-snackbar>
  </v-app>
</template>

<script setup>
import { computed, onMounted, ref } from 'vue'
import api from '../lib/api'
import { daysUntil, dueLabel, isLate } from '../lib/tasks'
import TaskDialog from './TaskDialog.vue'

const tasks = ref([])
const projects = ref([])
const loading = ref(true)
const failed = ref(false)
const dialog = ref(false)
const selected = ref({})
const notice = ref({ show: false })

const dateLine = new Date().toLocaleDateString('en-US', { weekday: 'long', month: 'long', day: 'numeric' })

const openTasks = computed(() => tasks.value.filter((t) => t.status !== 'Done'))
const activeProjects = computed(() => projects.value.filter((p) => p.status !== 'Completed'))

const groupFor = (task) => {
  if (!task.due_date) return 'No due date'
  const days = daysUntil(task.due_date)
  if (days < 0) return 'Overdue'
  if (days === 0) return 'Due today'
  return days <= 7 ? 'Next 7 days' : 'Later'
}

const groups = computed(() => {
  const sorted = [...openTasks.value].sort((a, b) => (a.due_date || '9999').localeCompare(b.due_date || '9999'))
  return ['Overdue', 'Due today', 'Next 7 days', 'Later', 'No due date']
    .map((name) => ({ name, tasks: sorted.filter((t) => groupFor(t) === name) }))
    .filter((group) => group.tasks.length)
})

const progress = (project) => {
  const mine = tasks.value.filter((t) => t.project_id === project.id)
  return mine.length ? `${mine.filter((t) => t.status === 'Done').length} of ${mine.length} done` : 'No tasks'
}

const openTask = (task) => {
  selected.value = task
  dialog.value = true
}

const setStatus = async (task, status) => {
  const previous = task.status
  task.status = status
  try {
    await api.put(`/api/v1/projects/${task.project_id}/tasks/${task.id}`, { task: { status } })
    notice.value = status === 'Done'
      ? { show: true, text: `Done: ${task.title}`, undo: () => setStatus(task, previous) }
      : { show: false }
  } catch {
    task.status = previous
    notice.value = { show: true, text: `"${task.title}" wasn't updated. Try again.` }
  }
}

const load = async () => {
  try {
    const [taskResponse, projectResponse] = await Promise.all([api.get('/api/v1/tasks'), api.get('/api/v1/projects')])
    tasks.value = taskResponse.data
    projects.value = projectResponse.data
    failed.value = false
  } catch {
    failed.value = true
  } finally {
    loading.value = false
  }
}

onMounted(load)
</script>

<style scoped>
.layout { display: grid; grid-template-columns: minmax(0, 1fr) 260px; gap: 48px; align-items: start; }
.group { margin-bottom: 32px; }
.group h2 { margin-bottom: 10px; font-size: 1.125rem; }
.count { margin-left: 4px; font-family: var(--font-body); font-weight: 400; font-size: 1rem; letter-spacing: 0; }
ul { margin: 0; padding: 0; list-style: none; }
.group li { display: flex; align-items: center; gap: 4px; padding: 8px 16px 8px 6px; }
.group li + li { border-top: 1px solid var(--rule); }
.tick { display: grid; place-items: center; flex: none; width: 44px; height: 44px; cursor: pointer; }
.tick input { width: 20px; height: 20px; accent-color: var(--accent); cursor: pointer; }
.what { flex: 1; min-width: 0; display: grid; justify-items: start; }
.what a { font-size: 0.875rem; text-decoration: none; }
.what a:hover { text-decoration: underline; }
.title { font-weight: 500; overflow-wrap: anywhere; }
.meta { display: flex; flex-wrap: wrap; justify-content: flex-end; align-items: center; gap: 4px 12px; font-size: 0.9375rem; }
.tag { padding: 1px 8px; border-radius: 999px; background: var(--sunken); font-size: 0.875rem; }
.tag.high { background: none; padding: 0; color: var(--warn); font-weight: 500; }
aside h2 { margin-bottom: 8px; font-size: 1.125rem; }
aside h2 a { text-decoration: none; }
.project-list { margin-bottom: 16px; }
.project-list li { display: grid; padding: 10px 0; border-bottom: 1px solid var(--rule); }
.project-list a { font-weight: 500; text-decoration: none; }
.project-list a:hover { text-decoration: underline; }
.project-list span { font-size: 0.875rem; }
.visually-hidden { position: absolute; width: 1px; height: 1px; overflow: hidden; clip-path: inset(50%); }
@media (max-width: 860px) { .layout { grid-template-columns: minmax(0, 1fr); gap: 16px; } }
@media (max-width: 520px) { .meta { flex-direction: column; align-items: flex-end; flex: none; } }
</style>
