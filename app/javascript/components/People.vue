<template>
  <span class="people" :title="names" role="img" :aria-label="names">
    <span v-for="person in people.slice(0, room)" :key="person.id" :class="`tint-${colors[person.id % colors.length]}`">{{ initials(person.name) }}</span>
    <span v-if="people.length > room" class="rest">+{{ people.length - room }}</span>
  </span>
</template>

<script setup>
import { computed } from 'vue'
import colors from '../lib/colors'

const props = defineProps({ people: { type: Array, required: true }, room: { type: Number, default: 4 } })

const names = computed(() => props.people.map((p) => p.name).join(', '))
const initials = (name) => {
  const words = name.split(/\s+/)
  return [words[0], words.length > 1 ? words.at(-1) : ''].map((word) => [...word][0] || '').join('').toUpperCase()
}
</script>

<style scoped>
.people { display: inline-flex; flex: none; }
.people > span { display: grid; place-items: center; min-width: 26px; height: 26px; padding: 0 4px; border-radius: 13px; background: var(--tint); color: var(--on-tint); font-size: 0.75rem; font-weight: 700; line-height: 1; }
.people > span + span { margin-left: 3px; }
.people > .rest { background: var(--sunken); color: var(--ink); }
</style>
