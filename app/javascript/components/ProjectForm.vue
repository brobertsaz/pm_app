<template>
  <v-app>
    <p class="crumb"><a href="/projects">Projects</a></p>
    <div class="form">
      <h1>{{ isEditMode ? 'Edit project' : 'New project' }}</h1>
      <p v-if="!isEditMode" class="muted">Name it now and add its tasks on the next page. <a href="/templates">Start from a template</a> instead.</p>

      <v-form ref="formRef" @submit.prevent="submitForm">
        <v-text-field v-model="project.name" label="Name" :rules="[rules.required]" autofocus />
        <v-textarea v-model="project.description" label="What does finished look like?" :rules="[rules.required]" rows="3" />
        <v-text-field v-model="project.due_date" label="Due date (optional)" type="date" />
        <v-select v-model="project.status" :items="statusOptions" label="Status" />
        <v-select v-model="project.priority" :items="priorityOptions" label="Priority" />

        <p v-if="error" class="is-late" role="alert">{{ error }}</p>
        <div class="page-actions">
          <v-btn color="primary" height="44" type="submit" :loading="loading">{{ isEditMode ? 'Save changes' : 'Create project' }}</v-btn>
          <v-btn variant="text" height="44" :href="projectId ? `/projects/${projectId}` : '/projects'">Cancel</v-btn>
        </div>
      </v-form>
    </div>
  </v-app>
</template>

<script setup>
import { ref, reactive, onMounted } from 'vue'
import api from '../lib/api'

const props = defineProps({
  projectId: {
    type: Number,
    default: null
  }
})

const formRef = ref(null)
const error = ref('')
const loading = ref(false)
const isEditMode = ref(false)

const project = reactive({
  name: '',
  description: '',
  status: 'Not Started',
  priority: 'Medium',
  due_date: null
})

const statusOptions = ['Not Started', 'In Progress', 'Completed', 'On Hold']
const priorityOptions = ['Low', 'Medium', 'High']

const rules = {
  required: value => !!value || 'This field is required'
}

const fetchProject = async () => {
  if (!props.projectId) return

  loading.value = true
  try {
    const response = await api.get(`/api/v1/projects/${props.projectId}`)
    Object.assign(project, response.data)
    isEditMode.value = true
  } catch {
    error.value = "The project didn't load. Reload the page to try again."
  } finally {
    loading.value = false
  }
}

const submitForm = async () => {
  const { valid } = await formRef.value.validate()
  if (!valid || loading.value) return

  loading.value = true
  error.value = ''
  try {
    const { name, description, status, priority, due_date } = project
    const payload = { project: { name, description, status, priority, due_date: due_date || null } }
    const { data } = isEditMode.value
      ? await api.put(`/api/v1/projects/${props.projectId}`, payload)
      : await api.post('/api/v1/projects', payload)
    window.location.href = `/projects/${data.id}`
  } catch (e) {
    error.value = e.response?.data?.errors?.join(', ') || "The project wasn't saved. Try again."
    loading.value = false
  }
}

onMounted(() => {
  if (props.projectId) {
    fetchProject()
  }
})
</script>

<style scoped>
.form { max-width: 560px; }
h1 { margin-bottom: 8px; }
.v-form { display: grid; gap: 4px; margin-top: 24px; }
</style>
