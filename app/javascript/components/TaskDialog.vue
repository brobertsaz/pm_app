<template>
  <v-dialog :model-value="modelValue" max-width="520" @update:model-value="$emit('update:modelValue', $event)">
    <v-card>
      <v-form class="task-form" @submit.prevent="save">
        <h2>{{ form.id ? 'Edit task' : 'New task' }}</h2>

        <v-text-field v-model="form.title" label="What needs doing?" autofocus hide-details />
        <v-select v-if="!form.id && !projectId" v-model="form.project_id" :items="projects" item-title="name" item-value="id" label="Project" hide-details />
        <div class="pair">
          <v-text-field v-model="form.due_date" label="Due date" type="date" hide-details />
          <v-select v-model="form.priority" :items="PRIORITIES" label="Priority" hide-details />
        </div>
        <v-select v-model="form.status" :items="STATUSES" label="Status" hide-details />
        <v-textarea v-model="form.description" label="Notes (optional)" rows="3" hide-details />

        <p v-if="error" class="is-late" role="alert">{{ error }}</p>

        <div v-if="confirming" class="actions">
          <p>Delete this task? This can't be undone.</p>
          <v-btn variant="text" @click="confirming = false">Keep it</v-btn>
          <v-btn color="error" :loading="busy" @click="remove">Delete task</v-btn>
        </div>
        <div v-else class="actions">
          <v-btn v-if="form.id" variant="text" color="error" @click="confirming = true">Delete</v-btn>
          <span class="spacer"></span>
          <v-btn variant="text" @click="$emit('update:modelValue', false)">Cancel</v-btn>
          <v-btn color="primary" type="submit" :loading="busy" :disabled="!canSave">{{ form.id ? 'Save' : 'Add task' }}</v-btn>
        </div>
      </v-form>
    </v-card>
  </v-dialog>
</template>

<script setup>
import { computed, ref, watch } from 'vue'
import api from '../lib/api'
import { PRIORITIES, STATUSES } from '../lib/tasks'

const props = defineProps({
  modelValue: { type: Boolean, default: false },
  // An existing task to edit, or starting values for a new one
  task: { type: Object, default: () => ({}) },
  projects: { type: Array, default: () => [] },
  // Set when every new task belongs to one project
  projectId: { type: Number, default: null }
})
const emit = defineEmits(['update:modelValue', 'changed'])

const form = ref({})
const busy = ref(false)
const confirming = ref(false)
const error = ref('')

watch(() => props.modelValue, (open) => {
  if (!open) return
  const { id = null, title = '', description = '', status, priority, due_date = null, project_id } = props.task
  form.value = {
    id, title, description, due_date,
    status: status || 'To Do',
    priority: priority || 'Medium',
    project_id: props.projectId || project_id || (props.projects.length === 1 ? props.projects[0].id : null)
  }
  confirming.value = false
  error.value = ''
})

const canSave = computed(() => Boolean(form.value.title?.trim() && form.value.project_id))
const url = () => `/api/v1/projects/${form.value.project_id}/tasks${form.value.id ? `/${form.value.id}` : ''}`

const run = async (request, failure) => {
  busy.value = true
  error.value = ''
  try {
    await request()
    emit('update:modelValue', false)
    emit('changed')
  } catch (e) {
    error.value = e.response?.data?.errors?.join(', ') || failure
  } finally {
    busy.value = false
  }
}

const save = () => {
  if (!canSave.value || busy.value) return
  const { title, description, status, priority, due_date } = form.value
  const task = { title: title.trim(), description, status, priority, due_date: due_date || null }
  return run(() => api[form.value.id ? 'put' : 'post'](url(), { task }), "The task wasn't saved. Try again.")
}

const remove = () => run(() => api.delete(url()), "The task wasn't deleted. Try again.")
</script>

<style scoped>
.task-form { display: grid; gap: 16px; padding: 24px; }
.pair { display: grid; grid-template-columns: repeat(auto-fit, minmax(min(100%, 180px), 1fr)); gap: 16px; }
.actions { display: flex; flex-wrap: wrap; align-items: center; gap: 8px; }
.actions p { flex: 1 1 100%; }
.spacer { flex: 1; }
</style>
