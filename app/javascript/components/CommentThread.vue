<template>
  <section>
    <h2>Comments</h2>
    <ul v-if="comments.length" class="comments-list">
      <li v-for="comment in comments" :key="comment.id">
        <p class="muted byline">
          <span>{{ comment.user.email }}, {{ formatDate(comment.created_at) }}</span>
          <v-btn v-if="isCommentOwner(comment)" icon="mdi-delete-outline" size="32" variant="text" aria-label="Delete comment" :loading="deletingCommentId === comment.id" @click="deleteComment(comment.id)" />
        </p>
        <p class="body">{{ comment.body }}</p>
      </li>
    </ul>
    <v-textarea v-model="newComment" label="Add a comment" rows="2" auto-grow hide-details :disabled="submitting" @keydown.ctrl.enter="submitComment" @keydown.meta.enter="submitComment" />
    <p v-if="error" class="is-late" role="alert">{{ error }}</p>
    <v-btn v-if="newComment.trim()" color="primary" height="40" class="mt-3" :loading="submitting" @click="submitComment">Comment</v-btn>
  </section>
</template>

<script setup>
import { ref, reactive, onMounted, computed } from 'vue'
import axios from 'axios'

const props = defineProps({
  commentableType: {
    type: String,
    required: true,
    validator: value => ['Project', 'Task'].includes(value)
  },
  commentableId: {
    type: Number,
    required: true
  }
})

const comments = reactive([])
const newComment = ref('')
const error = ref('')
const loading = ref(false)
const submitting = ref(false)
const deletingCommentId = ref(null)
const currentUserId = ref(null)

const showError = (message) => { error.value = message }

const getApiPath = () => {
  const typeMap = {
    'Project': 'projects',
    'Task': 'tasks'
  }
  return `/api/v1/${typeMap[props.commentableType]}/${props.commentableId}/comments`
}

const formatDate = (dateString) => {
  const date = new Date(dateString)
  const now = new Date()
  const diffInMs = now - date
  const diffInMinutes = Math.floor(diffInMs / 60000)
  const diffInHours = Math.floor(diffInMs / 3600000)
  const diffInDays = Math.floor(diffInMs / 86400000)

  if (diffInMinutes < 1) return 'just now'
  if (diffInMinutes < 60) return `${diffInMinutes}m ago`
  if (diffInHours < 24) return `${diffInHours}h ago`
  if (diffInDays < 7) return `${diffInDays}d ago`

  return date.toLocaleDateString('en-US', {
    month: 'short',
    day: 'numeric',
    year: date.getFullYear() !== now.getFullYear() ? 'numeric' : undefined
  })
}

const isCommentOwner = (comment) => {
  return currentUserId.value === comment.user.id
}

const fetchComments = async () => {
  loading.value = true
  try {
    const response = await axios.get(getApiPath())
    comments.length = 0
    comments.push(...response.data)
  } catch {
    showError("The comments didn't load. Reload the page to try again.")
  } finally {
    loading.value = false
  }
}

const submitComment = async () => {
  if (!newComment.value.trim()) return

  submitting.value = true
  error.value = ''
  try {
    const csrfToken = document.querySelector('meta[name="csrf-token"]')?.content
    const config = {
      headers: {
        'X-CSRF-Token': csrfToken
      }
    }

    const response = await axios.post(
      getApiPath(),
      { comment: { body: newComment.value } },
      config
    )

    comments.push(response.data)
    newComment.value = ''

    // Scroll to bottom
    setTimeout(() => {
      const container = document.querySelector('.comments-list')
      if (container) {
        container.scrollTop = container.scrollHeight
      }
    }, 0)
  } catch {
    showError("Your comment wasn't posted. Try again.")
  } finally {
    submitting.value = false
  }
}

const deleteComment = async (commentId) => {
  if (!confirm('Are you sure you want to delete this comment?')) return

  deletingCommentId.value = commentId
  try {
    const csrfToken = document.querySelector('meta[name="csrf-token"]')?.content
    const config = {
      headers: {
        'X-CSRF-Token': csrfToken
      }
    }

    await axios.delete(
      `${getApiPath()}/${commentId}`,
      config
    )

    const index = comments.findIndex(c => c.id === commentId)
    if (index > -1) {
      comments.splice(index, 1)
    }
  } catch {
    showError("The comment wasn't deleted. Try again.")
  } finally {
    deletingCommentId.value = null
  }
}

const getCurrentUser = async () => {
  try {
    const response = await axios.get('/api/v1/current_user')
    currentUserId.value = response.data.id
  } catch (error) {
    console.error('Error fetching current user:', error)
  }
}

onMounted(() => {
  fetchComments()
  getCurrentUser()
})
</script>

<style scoped>
h2 { margin-bottom: 12px; }
ul { max-height: 400px; margin: 0 0 16px; padding: 0; overflow-y: auto; list-style: none; }
li { padding: 10px 0; border-top: 1px solid var(--rule); }
.byline { display: flex; align-items: center; justify-content: space-between; font-size: 0.875rem; }
.body { white-space: pre-wrap; overflow-wrap: anywhere; }
</style>
