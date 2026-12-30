<template>
  <ul v-if="activities.length">
    <li v-for="activity in activities" :key="activity.id">
      <span>{{ activity.description }}</span>
      <time class="muted" :datetime="activity.created_at">{{ formatDate(activity.created_at) }}</time>
    </li>
  </ul>
  <p v-else class="muted">Nothing has changed yet.</p>
</template>

<script setup>
defineProps({
  activities: {
    type: Array,
    required: true,
    default: () => []
  }
})

const formatDate = (dateString) => {
  if (!dateString) return ''

  const date = new Date(dateString)
  const now = new Date()
  const diffInSeconds = Math.floor((now - date) / 1000)

  if (diffInSeconds < 60) {
    return 'Just now'
  }

  if (diffInSeconds < 3600) {
    const minutes = Math.floor(diffInSeconds / 60)
    return `${minutes}m ago`
  }

  if (diffInSeconds < 86400) {
    const hours = Math.floor(diffInSeconds / 3600)
    return `${hours}h ago`
  }

  if (diffInSeconds < 604800) {
    const days = Math.floor(diffInSeconds / 86400)
    return `${days}d ago`
  }

  return date.toLocaleDateString()
}
</script>

<style scoped>
ul { margin: 0; padding: 0; list-style: none; }
li { display: flex; justify-content: space-between; gap: 16px; padding: 10px 0; border-top: 1px solid var(--rule); }
time { flex: none; font-size: 0.9375rem; }
</style>
