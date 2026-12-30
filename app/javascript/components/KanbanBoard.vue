<template>
  <v-app>
    <header class="page-head">
      <component :is="projectId ? 'h2' : 'h1'">{{ projectId ? 'Tasks' : 'Board' }}</component>
      <div class="page-actions">
        <template v-if="!projectId">
          <a class="button-link" href="/">See as list</a>
          <v-select v-model="filterId" :items="projects" item-title="name" item-value="id" label="Project" density="compact" width="220" clearable hide-details />
        </template>
        <v-btn color="primary" height="40" prepend-icon="mdi-plus" @click="openTask({})">New task</v-btn>
      </div>
    </header>

    <v-skeleton-loader v-if="loading" type="list-item-two-line@3" color="transparent" />

    <div v-else-if="failed" class="panel load-error" role="alert">
      The tasks didn't load. <button class="link-button" @click="load">Try again</button>
    </div>

    <div v-else class="board">
      <section
        v-for="column in columns"
        :key="column.status"
        :class="{ over: over === column.status }"
        @dragover.prevent="over = column.status"
        @dragleave.self="over = null"
        @drop="drop(column.status)"
      >
        <h3>{{ column.label }} <span class="muted">{{ column.tasks.length }}</span></h3>
        <article
          v-for="task in column.tasks"
          :key="task.id"
          draggable="true"
          @dragstart="dragged = task"
          @dragend="dragged = over = null"
        >
          <button class="link-button" @click="openTask(task)">{{ task.title }}</button>
          <p v-if="!projectId" class="muted">{{ task.project?.name }}</p>
          <p v-if="task.due_date || task.priority === 'High'" class="meta">
            <span :class="isLate(task) ? 'is-late' : 'muted'">{{ dueLabel(task) }}</span>
            <span v-if="task.priority === 'High' && task.status !== 'Done'" class="high">High priority</span>
          </p>
        </article>
        <button class="add" @click="openTask({ status: column.status })">Add task</button>
      </section>
    </div>

    <TaskDialog v-model="dialog" :task="selected" :projects="projects" :project-id="projectId || filterId" @changed="load" />
    <v-snackbar v-model="failedMove" :timeout="5000">The task wasn't moved. Try again.</v-snackbar>
  </v-app>
</template>

<script setup>
import { computed, onMounted, onUnmounted, ref } from 'vue'
import api from '../lib/api'
import { STATUSES, dueLabel, isLate } from '../lib/tasks'
import { useWebSocket } from '../composables/useWebSocket'
import TaskDialog from './TaskDialog.vue'

const props = defineProps({ projectId: { type: Number, default: null } })

const tasks = ref([])
const projects = ref([])
const filterId = ref(null)
const loading = ref(true)
const failed = ref(false)
const failedMove = ref(false)
const dialog = ref(false)
const selected = ref({})
const dragged = ref(null)
const over = ref(null)

const LABELS = { 'To Do': 'To do', 'In Progress': 'In progress', Done: 'Done' }
const columns = computed(() => STATUSES.map((status) => ({
  status,
  label: LABELS[status],
  tasks: tasks.value.filter((t) => (t.status || 'To Do') === status && (!filterId.value || t.project_id === filterId.value))
})))

const openTask = (task) => {
  selected.value = task
  dialog.value = true
}

const drop = async (status) => {
  const task = dragged.value
  over.value = null
  if (!task || task.status === status) return

  const previous = task.status
  task.status = status
  try {
    await api.put(`/api/v1/projects/${task.project_id}/tasks/${task.id}`, { task: { status } })
  } catch {
    task.status = previous
    failedMove.value = true
  }
}

const load = async () => {
  try {
    const [taskResponse, projectResponse] = await Promise.all([
      api.get(props.projectId ? `/api/v1/projects/${props.projectId}/tasks` : '/api/v1/tasks'),
      props.projectId ? { data: [] } : api.get('/api/v1/projects')
    ])
    tasks.value = taskResponse.data
    projects.value = projectResponse.data
    failed.value = false
  } catch {
    failed.value = true
  } finally {
    loading.value = false
  }
}

const ws = useWebSocket()

onMounted(() => {
  load()
  if (!props.projectId) return
  ws.subscribe('TaskChannel', { project_id: props.projectId })
  ws.onMessage('TaskChannel', load)
})
onUnmounted(() => ws.disconnect())
</script>

<style scoped>
.page-head { margin-bottom: 16px; }
.board { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 16px; align-items: start; }
section { display: grid; gap: 8px; padding: 12px; border: 1px solid transparent; border-radius: var(--radius); background: var(--sunken); }
section.over { border-color: var(--accent); }
h3 { padding: 4px 4px 6px; }
h3 span { margin-left: 4px; font-family: var(--font-body); font-weight: 400; }
article { position: relative; padding: 12px; border: 1px solid var(--rule); border-radius: var(--radius-control); background: var(--surface); cursor: grab; }
article:hover { border-color: var(--muted); }
article .link-button { font-weight: 500; overflow-wrap: anywhere; }
article .link-button::after { content: ''; position: absolute; inset: 0; }
article p { font-size: 0.875rem; }
.meta { display: flex; flex-wrap: wrap; gap: 0 12px; margin-top: 6px; }
.high { color: var(--warn); font-weight: 500; }
.add { height: 40px; border: 0; border-radius: var(--radius-control); background: none; color: var(--muted); cursor: pointer; }
.add:hover { background: var(--surface); color: var(--ink); }
@media (max-width: 760px) { .board { grid-template-columns: minmax(0, 1fr); } }
</style>
