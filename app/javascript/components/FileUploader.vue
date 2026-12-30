<template>
  <section>
    <h2>Files</h2>
    <ul v-if="files.length">
      <li v-for="file in files" :key="file.id">
        <v-icon :icon="getFileIcon(file.filename)" />
        <a :href="getDownloadUrl(file.id)" target="_blank">{{ file.filename }}</a>
        <span class="muted">{{ formatFileSize(file.byte_size) }}</span>
        <v-btn icon="mdi-delete-outline" size="32" variant="text" :aria-label="`Delete ${file.filename}`" :loading="deletingFileId === file.id" @click="deleteFile(file.id)" />
      </li>
    </ul>
    <div class="drop" :class="{ dragging: isDragging }" @dragover.prevent="isDragging = true" @dragleave.prevent="isDragging = false" @drop.prevent="handleDrop">
      <v-progress-linear v-if="uploading" :model-value="uploadProgress" color="primary" rounded aria-label="Upload progress" />
      <template v-else>
        <span class="muted">Drop files here, or</span>
        <v-btn variant="outlined" height="40" @click="fileInput.click()">Choose files</v-btn>
      </template>
      <input ref="fileInput" type="file" multiple hidden aria-label="Choose files" @change="handleFileSelect">
    </div>
    <v-snackbar v-model="showError" :timeout="5000">{{ errorMessage }}</v-snackbar>
  </section>
</template>

<script setup>
import { ref, reactive, onMounted } from 'vue'
import axios from 'axios'

const props = defineProps({
  attachableType: {
    type: String,
    required: true,
    validator: value => ['Project', 'Task'].includes(value)
  },
  attachableId: {
    type: Number,
    required: true
  }
})

const fileInput = ref(null)
const files = reactive([])
const isDragging = ref(false)
const uploading = ref(false)
const uploadProgress = ref(0)
const deletingFileId = ref(null)
const showError = ref(false)
const errorMessage = ref('')

const getApiPath = () => {
  const typeMap = {
    'Project': 'projects',
    'Task': 'tasks'
  }
  return `/api/v1/${typeMap[props.attachableType]}/${props.attachableId}`
}

const getFileIcon = (filename) => {
  const ext = filename.split('.').pop().toLowerCase()
  const iconMap = {
    'pdf': 'mdi-file-pdf',
    'doc': 'mdi-file-word',
    'docx': 'mdi-file-word',
    'xls': 'mdi-file-excel',
    'xlsx': 'mdi-file-excel',
    'ppt': 'mdi-file-powerpoint',
    'pptx': 'mdi-file-powerpoint',
    'jpg': 'mdi-file-image',
    'jpeg': 'mdi-file-image',
    'png': 'mdi-file-image',
    'gif': 'mdi-file-image',
    'zip': 'mdi-file-zip',
    'rar': 'mdi-file-zip',
    'txt': 'mdi-file-document',
    'csv': 'mdi-file-csv'
  }
  return iconMap[ext] || 'mdi-file'
}

const formatFileSize = (bytes) => {
  if (bytes === 0) return '0 Bytes'
  const k = 1024
  const sizes = ['Bytes', 'KB', 'MB', 'GB']
  const i = Math.floor(Math.log(bytes) / Math.log(k))
  return Math.round((bytes / Math.pow(k, i)) * 100) / 100 + ' ' + sizes[i]
}

const formatDate = (dateString) => {
  const date = new Date(dateString)
  return date.toLocaleDateString('en-US', {
    month: 'short',
    day: 'numeric',
    year: 'numeric'
  })
}

const getDownloadUrl = (fileId) => {
  return `${getApiPath()}/files/${fileId}/download`
}

const handleFileSelect = (event) => {
  const selectedFiles = Array.from(event.target.files)
  uploadFiles(selectedFiles)
}

const handleDrop = (event) => {
  isDragging.value = false
  const droppedFiles = Array.from(event.dataTransfer.files)
  uploadFiles(droppedFiles)
}

const uploadFiles = async (filesToUpload) => {
  if (filesToUpload.length === 0) return

  uploading.value = true
  uploadProgress.value = 0

  try {
    const csrfToken = document.querySelector('meta[name="csrf-token"]')?.content

    for (let i = 0; i < filesToUpload.length; i++) {
      const file = filesToUpload[i]
      const formData = new FormData()
      formData.append('files[]', file)

      try {
        const response = await axios.post(
          `${getApiPath()}/files`,
          formData,
          {
            headers: {
              'X-CSRF-Token': csrfToken,
              'Content-Type': 'multipart/form-data'
            },
            onUploadProgress: (progressEvent) => {
              const progress = Math.round(
                ((i + progressEvent.loaded / progressEvent.total) / filesToUpload.length) * 100
              )
              uploadProgress.value = progress
            }
          }
        )

        files.push(...response.data)
      } catch (error) {
        errorMessage.value = `Failed to upload ${file.name}`
        showError.value = true
        console.error('Error uploading file:', error)
      }
    }

  } catch (error) {
    errorMessage.value = 'Failed to upload files'
    showError.value = true
    console.error('Error uploading files:', error)
  } finally {
    uploading.value = false
    uploadProgress.value = 0
    if (fileInput.value) {
      fileInput.value.value = ''
    }
  }
}

const deleteFile = async (fileId) => {
  if (!confirm('Are you sure you want to delete this file?')) return

  deletingFileId.value = fileId
  try {
    const csrfToken = document.querySelector('meta[name="csrf-token"]')?.content
    const config = {
      headers: {
        'X-CSRF-Token': csrfToken
      }
    }

    await axios.delete(
      `${getApiPath()}/files/${fileId}`,
      config
    )

    const index = files.findIndex(f => f.id === fileId)
    if (index > -1) {
      files.splice(index, 1)
    }

  } catch (error) {
    errorMessage.value = 'Failed to delete file'
    showError.value = true
    console.error('Error deleting file:', error)
  } finally {
    deletingFileId.value = null
  }
}

const fetchFiles = async () => {
  try {
    const response = await axios.get(`${getApiPath()}/files`)
    files.length = 0
    files.push(...response.data)
  } catch (error) {
    console.error('Error fetching files:', error)
  }
}

onMounted(() => {
  fetchFiles()
})
</script>

<style scoped>
h2 { margin-bottom: 12px; }
ul { margin: 0 0 16px; padding: 0; list-style: none; }
li { display: flex; align-items: center; gap: 10px; padding: 8px 0; border-top: 1px solid var(--rule); }
li a { flex: 1; min-width: 0; overflow-wrap: anywhere; }
li span { flex: none; font-size: 0.875rem; }
.drop { display: flex; flex-wrap: wrap; align-items: center; justify-content: center; gap: 12px; min-height: 88px; padding: 16px; border: 1px dashed var(--muted); border-radius: var(--radius); }
.drop.dragging { border-color: var(--accent); background: var(--accent-soft); }
</style>
