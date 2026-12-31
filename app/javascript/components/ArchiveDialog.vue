<template>
  <Modal label="Archive" @close="$emit('close')">
    <h2>Archive</h2>
    <p v-if="error" class="is-late" role="alert">{{ error }}</p>
    <p v-else-if="!archive" class="muted">Loading</p>
    <p v-else-if="!archive.cards.length && !archive.lists.length" class="muted">Archived cards and lists wait here until you bring them back or delete them.</p>
    <template v-else>
      <input v-model="words" class="input" type="search" placeholder="Find in the archive" aria-label="Find in the archive">
      <p v-if="!found.lists.length && !found.cards.length" class="muted none">Nothing here by that name. The search box at the top also looks inside cards.</p>
      <section v-for="kind in ['lists', 'cards']" v-show="found[kind].length" :key="kind">
        <h3>{{ kind === 'lists' ? 'Lists' : 'Cards' }} <span class="muted">{{ found[kind].length }}</span></h3>
        <ul class="rows">
          <li v-for="record in found[kind]" :key="record.id">
            <a v-if="kind === 'cards'" :href="`?card=${record.id}`" @click.prevent="emit('open', record.id)">{{ record.title }}</a>
            <span v-else>{{ record.name }} ({{ record.cards }} {{ record.cards === 1 ? 'card' : 'cards' }})</span>
            <template v-if="confirming === record">
              <button class="btn" @click="confirming = null">Keep</button>
              <button class="btn danger" @click="remove(kind, record)">Delete for good</button>
            </template>
            <template v-else>
              <button class="btn" @click="restore(kind, record)">Restore</button>
              <button class="btn quiet" @click="confirming = record">Delete</button>
            </template>
          </li>
        </ul>
      </section>
    </template>
  </Modal>
</template>

<script setup>
import { computed, onMounted, ref } from 'vue'
import api from '../lib/api'
import Modal from './Modal.vue'

const props = defineProps({ boardId: { type: Number, required: true } })
const emit = defineEmits(['restored', 'open', 'close'])

const archive = ref(null)
const confirming = ref(null)
const words = ref('')
const found = computed(() => {
  const wanted = words.value.toLowerCase().split(/\s+/)
  const matches = (record) => wanted.every((word) => (record.title || record.name).toLowerCase().includes(word))
  return { lists: archive.value.lists.filter(matches), cards: archive.value.cards.filter(matches) }
})
const error = ref('')

const attempt = async (action) => {
  error.value = ''
  try { await action() } catch (e) { error.value = e.message }
}
const load = () => attempt(async () => { archive.value = await api('GET', `/boards/${props.boardId}/archive`) })

const restore = (kind, record) => attempt(async () => {
  await api('POST', `/${kind}/${record.id}/restore`)
  await load()
  emit('restored')
})

const remove = (kind, record) => attempt(async () => {
  await api('DELETE', `/${kind}/${record.id}`)
  confirming.value = null
  await load()
})

onMounted(load)
</script>

<style scoped>
h2 { margin-bottom: 12px; }
section { margin-top: 16px; }
li { display: flex; flex-wrap: wrap; align-items: center; gap: 8px; padding: 10px 0; }
h3 .muted { font: 400 0.9375rem var(--font-body); letter-spacing: 0; }
.none { margin-top: 12px; }
li span, li a { flex: 1 1 160px; overflow-wrap: anywhere; }
</style>
