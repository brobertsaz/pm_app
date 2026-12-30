<template>
  <v-app>
    <header class="page-head">
      <h1>Projects</h1>
      <div class="page-actions">
        <ExportMenu v-if="projects.length" />
        <a class="button-link" href="/templates">Templates</a>
        <v-btn color="primary" height="40" prepend-icon="mdi-plus" href="/projects/new">New project</v-btn>
      </div>
    </header>

    <v-skeleton-loader v-if="loading" type="table-row@4" color="transparent" />

    <div v-else-if="failed" class="panel load-error" role="alert">
      Your projects didn't load. <button class="link-button" @click="load">Try again</button>
    </div>

    <section v-else-if="!projects.length" class="panel empty">
      <h2>No projects yet</h2>
      <p>A project is anything with more than one step, like a remodel, a trip or a launch.</p>
      <v-btn color="primary" height="44" href="/projects/new">Create your first project</v-btn>
    </section>

    <table v-else>
      <thead>
        <tr><th>Project</th><th>Tasks done</th><th>Status</th><th>Priority</th><th>Due</th><th><span class="visually-hidden">Actions</span></th></tr>
      </thead>
      <tbody>
        <tr v-for="project in projects" :key="project.id">
          <td class="name">
            <a :href="`/projects/${project.id}`">{{ project.name }}</a>
            <span class="muted">{{ project.description }}</span>
          </td>
          <td class="done">
            <template v-if="project.tasks.length">
              {{ finished(project) }} of {{ project.tasks.length }}
              <div class="progress"><span :style="{ width: `${(finished(project) / project.tasks.length) * 100}%` }"></span></div>
            </template>
            <span v-else class="muted">No tasks</span>
          </td>
          <td>{{ project.status }}</td>
          <td>{{ project.priority }}</td>
          <td :class="{ 'is-late': late(project) }">{{ project.due_date ? formatDay(project.due_date) : '' }}</td>
          <td class="more">
            <v-menu>
              <template #activator="{ props: menu }">
                <v-btn v-bind="menu" icon="mdi-dots-horizontal" variant="text" size="40" :aria-label="`Actions for ${project.name}`" />
              </template>
              <v-list>
                <v-list-item :href="`/projects/${project.id}/edit`" title="Edit" />
                <v-list-item title="Delete" base-color="error" @click="toDelete = project" />
              </v-list>
            </v-menu>
          </td>
        </tr>
      </tbody>
    </table>

    <v-dialog :model-value="Boolean(toDelete)" max-width="440" @update:model-value="toDelete = null">
      <v-card v-if="toDelete">
        <div class="confirm">
          <h2>Delete {{ toDelete.name }}?</h2>
          <p>Its {{ toDelete.tasks.length }} {{ toDelete.tasks.length === 1 ? 'task' : 'tasks' }}, comments and files go too. This can't be undone.</p>
          <p v-if="deleteFailed" class="is-late" role="alert">The project wasn't deleted. Try again.</p>
          <div class="page-actions">
            <v-btn variant="text" @click="toDelete = null">Keep it</v-btn>
            <v-btn color="error" :loading="deleting" @click="remove">Delete project</v-btn>
          </div>
        </div>
      </v-card>
    </v-dialog>
  </v-app>
</template>

<script setup>
import { onMounted, ref, watch } from 'vue'
import api from '../lib/api'
import { daysUntil, formatDay } from '../lib/tasks'
import ExportMenu from './ExportMenu.vue'

const projects = ref([])
const loading = ref(true)
const failed = ref(false)
const toDelete = ref(null)
const deleting = ref(false)
const deleteFailed = ref(false)

const finished = (project) => project.tasks.filter((t) => t.status === 'Done').length
const late = (project) => project.due_date && project.status !== 'Completed' && daysUntil(project.due_date) < 0

const load = async () => {
  try {
    projects.value = (await api.get('/api/v1/projects')).data
    failed.value = false
  } catch {
    failed.value = true
  } finally {
    loading.value = false
  }
}

const remove = async () => {
  deleting.value = true
  deleteFailed.value = false
  try {
    await api.delete(`/api/v1/projects/${toDelete.value.id}`)
    projects.value = projects.value.filter((p) => p.id !== toDelete.value.id)
    toDelete.value = null
  } catch {
    deleteFailed.value = true
  } finally {
    deleting.value = false
  }
}

watch(toDelete, () => { deleteFailed.value = false })
onMounted(load)
</script>

<style scoped>
table { width: 100%; border-collapse: collapse; font-variant-numeric: tabular-nums; }
th { padding: 8px 16px 8px 0; color: var(--muted); font-size: 0.875rem; font-weight: 500; text-align: left; white-space: nowrap; }
td { padding: 14px 16px 14px 0; border-top: 1px solid var(--rule); vertical-align: middle; }
.name { width: 45%; }
.name a { display: block; font-weight: 500; text-decoration: none; }
.name a:hover { text-decoration: underline; }
.name span { display: block; font-size: 0.9375rem; }
.done { width: 150px; }
.done .progress { max-width: 110px; margin-top: 6px; }
.more { width: 48px; padding-right: 0; text-align: right; }
.confirm { display: grid; gap: 12px; padding: 24px; }
.confirm .page-actions { justify-content: flex-end; }
.visually-hidden { position: absolute; width: 1px; height: 1px; overflow: hidden; clip-path: inset(50%); }
@media (max-width: 760px) {
  thead { display: none; }
  tr { position: relative; display: flex; flex-wrap: wrap; gap: 4px 16px; padding: 14px 0; border-top: 1px solid var(--rule); }
  td { padding: 0; border: 0; font-size: 0.9375rem; }
  .name { width: 100%; padding-right: 48px; font-size: 1rem; }
  .done { width: 100%; }
  .more { position: absolute; top: 8px; right: 0; }
}
</style>
