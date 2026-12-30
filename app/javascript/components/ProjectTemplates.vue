<template>
  <v-app>
    <p class="crumb"><a href="/projects">Projects</a></p>
    <header class="page-head">
      <div>
        <h1>Templates</h1>
        <p>A saved list of tasks for work you do more than once.</p>
      </div>
      <div class="page-actions">
        <v-btn variant="outlined" height="40" @click="toggleShared">{{ shared ? 'My templates' : 'Shared templates' }}</v-btn>
        <v-btn color="primary" height="40" prepend-icon="mdi-plus" @click="edit(null)">New template</v-btn>
      </div>
    </header>

    <v-skeleton-loader v-if="loading" type="list-item-two-line@3" color="transparent" />

    <div v-else-if="failed" class="panel load-error" role="alert">
      The templates didn't load. <button class="link-button" @click="load">Try again</button>
    </div>

    <section v-else-if="!templates.length" class="panel empty">
      <h2>{{ shared ? 'Nothing shared yet' : 'No templates yet' }}</h2>
      <p>{{ shared ? 'Templates that people choose to share show up here.' : 'Write one from scratch, or copy the tasks from a project you have already set up.' }}</p>
      <v-btn v-if="!shared" color="primary" height="44" @click="edit(null)">Create a template</v-btn>
    </section>

    <ul v-else class="panel">
      <li v-for="template in templates" :key="template.id">
        <div class="about">
          <h2>{{ template.name }}</h2>
          <p class="muted">{{ template.description }}</p>
          <details v-if="template.template_tasks.length">
            <summary>{{ count(template) }}</summary>
            <ol><li v-for="task in ordered(template)" :key="task.id">{{ task.title }}</li></ol>
          </details>
          <p v-else class="muted">No tasks</p>
        </div>
        <div class="page-actions">
          <template v-if="template.user.id === userId">
            <v-btn variant="text" color="error" @click="toDelete = template">Delete</v-btn>
            <v-btn variant="text" @click="edit(template)">Edit</v-btn>
          </template>
          <v-btn variant="outlined" height="40" @click="start(template)">Use template</v-btn>
        </div>
      </li>
    </ul>

    <v-dialog v-model="editing" max-width="560">
      <v-card>
        <v-form class="dialog" @submit.prevent="save">
          <h2>{{ form.id ? 'Edit template' : 'New template' }}</h2>
          <v-select v-if="!form.id && projects.length" :items="projects" item-title="name" item-value="id" label="Copy from a project (optional)" hide-details @update:model-value="copyFrom" />
          <v-text-field v-model="form.name" label="Name" hide-details />
          <v-text-field v-model="form.description" label="What is it for?" hide-details />
          <v-textarea v-model="form.tasks" label="Tasks, one per line" rows="6" hide-details />
          <v-checkbox v-model="form.is_public" label="Share with everyone who uses this app" density="compact" hide-details />
          <p v-if="error" class="is-late" role="alert">{{ error }}</p>
          <div class="page-actions">
            <v-btn variant="text" @click="editing = false">Cancel</v-btn>
            <v-btn color="primary" type="submit" :loading="busy" :disabled="!form.name.trim() || !form.description.trim()">Save template</v-btn>
          </div>
        </v-form>
      </v-card>
    </v-dialog>

    <v-dialog :model-value="Boolean(using)" max-width="460" @update:model-value="using = null">
      <v-card v-if="using">
        <v-form class="dialog" @submit.prevent="createProject">
          <h2>New project from {{ using.name }}</h2>
          <v-text-field v-model="projectName" label="Project name" autofocus hide-details />
          <p class="muted">It starts with {{ count(using) }}.</p>
          <p v-if="error" class="is-late" role="alert">{{ error }}</p>
          <div class="page-actions">
            <v-btn variant="text" @click="using = null">Cancel</v-btn>
            <v-btn color="primary" type="submit" :loading="busy" :disabled="!projectName.trim()">Create project</v-btn>
          </div>
        </v-form>
      </v-card>
    </v-dialog>

    <v-dialog :model-value="Boolean(toDelete)" max-width="440" @update:model-value="toDelete = null">
      <v-card v-if="toDelete">
        <div class="dialog">
          <h2>Delete {{ toDelete.name }}?</h2>
          <p>Projects made from it stay as they are. This can't be undone.</p>
          <p v-if="error" class="is-late" role="alert">{{ error }}</p>
          <div class="page-actions">
            <v-btn variant="text" @click="toDelete = null">Keep it</v-btn>
            <v-btn color="error" :loading="busy" @click="remove">Delete template</v-btn>
          </div>
        </div>
      </v-card>
    </v-dialog>
  </v-app>
</template>

<script setup>
import { onMounted, ref } from 'vue'
import api from '../lib/api'

const templates = ref([])
const projects = ref([])
const userId = ref(null)
const shared = ref(false)
const loading = ref(true)
const failed = ref(false)
const editing = ref(false)
const form = ref({})
const original = ref(null)
const using = ref(null)
const projectName = ref('')
const toDelete = ref(null)
const busy = ref(false)
const error = ref('')

const ordered = (template) => [...template.template_tasks].sort((a, b) => a.position - b.position)
const count = (template) => `${template.template_tasks.length} ${template.template_tasks.length === 1 ? 'task' : 'tasks'}`

const load = async () => {
  try {
    templates.value = (await api.get(`/api/v1/project_templates${shared.value ? '/public' : ''}`)).data
    failed.value = false
  } catch {
    failed.value = true
  } finally {
    loading.value = false
  }
}

const toggleShared = () => {
  shared.value = !shared.value
  return load()
}

const edit = (template) => {
  original.value = template
  form.value = {
    id: template?.id,
    name: template?.name || '',
    description: template?.description || '',
    is_public: template?.is_public || false,
    tasks: template ? ordered(template).map((t) => t.title).join('\n') : ''
  }
  error.value = ''
  editing.value = true
}

const copyFrom = (id) => {
  const project = projects.value.find((p) => p.id === id)
  Object.assign(form.value, { name: project.name, description: project.description, tasks: project.tasks.map((t) => t.title).join('\n') })
}

// Lines that still match an existing task keep it, with its notes and priority; the rest are added or removed
const taskAttributes = () => {
  const existing = [...(original.value?.template_tasks || [])]
  const kept = form.value.tasks.split('\n').map((line) => line.trim()).filter(Boolean).map((title, position) => {
    const index = existing.findIndex((t) => t.title === title)
    return index === -1 ? { title, position } : { id: existing.splice(index, 1)[0].id, title, position }
  })
  return [...kept, ...existing.map(({ id }) => ({ id, _destroy: true }))]
}

const run = async (request, failure) => {
  busy.value = true
  error.value = ''
  try {
    await request()
  } catch (e) {
    error.value = e.response?.data?.errors?.join(', ') || failure
  } finally {
    busy.value = false
  }
}

const save = () => run(async () => {
  const { id, name, description, is_public } = form.value
  const project_template = { name, description, is_public, template_tasks_attributes: taskAttributes() }
  await (id ? api.put(`/api/v1/project_templates/${id}`, { project_template }) : api.post('/api/v1/project_templates', { project_template }))
  editing.value = false
  shared.value = false
  await load()
}, "The template wasn't saved. Try again.")

const start = (template) => {
  projectName.value = template.name
  error.value = ''
  using.value = template
}

const createProject = () => run(async () => {
  const { data } = await api.post(`/api/v1/project_templates/${using.value.id}/instantiate`, { project_name: projectName.value.trim() })
  window.location.href = `/projects/${data.project.id}`
}, "The project wasn't created. Try again.")

const remove = () => run(async () => {
  await api.delete(`/api/v1/project_templates/${toDelete.value.id}`)
  toDelete.value = null
  await load()
}, "The template wasn't deleted. Try again.")

onMounted(async () => {
  load()
  try {
    const [user, list] = await Promise.all([api.get('/api/v1/current_user'), api.get('/api/v1/projects')])
    userId.value = user.data.id
    projects.value = list.data
  } catch {
    failed.value = true
  }
})
</script>

<style scoped>
ul { margin: 0; padding: 0; list-style: none; }
ul > li { display: flex; flex-wrap: wrap; align-items: flex-start; justify-content: space-between; gap: 12px 24px; padding: 20px; }
ul > li + li { border-top: 1px solid var(--rule); }
.about { flex: 1 1 320px; min-width: 0; }
.about h2 { font-size: 1.125rem; }
details { margin-top: 8px; }
summary { width: fit-content; cursor: pointer; }
ol { margin: 8px 0 0; padding-left: 24px; }
.dialog { display: grid; gap: 16px; padding: 24px; }
.dialog .page-actions { justify-content: flex-end; }
</style>
