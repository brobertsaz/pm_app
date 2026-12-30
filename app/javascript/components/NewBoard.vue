<template>
  <form @submit.prevent="create">
    <label class="visually-hidden" for="new-board">Board name</label>
    <input id="new-board" v-model="name" class="input" maxlength="80" placeholder="Name your board, like Kitchen remodel" autocomplete="off">
    <ColorPicker v-model="color" />
    <div class="actions">
      <button class="btn primary" :disabled="!name.trim() || busy">Create board</button>
      <button type="button" class="btn" :disabled="busy" @click="picker.click()">{{ importing ? 'Importing' : 'Import from Trello' }}</button>
      <input ref="picker" type="file" accept=".json,application/json" hidden @change="importBoard">
    </div>
    <p class="muted" role="status">{{ importing ? 'Bringing your board over. A big one can take a minute.' : 'In Trello, open the board menu, choose Print, Export, and Share, then export as JSON.' }}</p>
  </form>
</template>

<script setup>
import { ref } from 'vue'
import api from '../lib/api'
import { showToast } from '../lib/toast'
import ColorPicker from './ColorPicker.vue'

const name = ref('')
const color = ref('green')
const busy = ref(false)
const importing = ref(false)
const picker = ref(null)

const create = async () => {
  busy.value = true
  try {
    const board = await api('POST', '/boards', { board: { name: name.value.trim(), color: color.value } })
    window.location.href = `/boards/${board.id}`
  } catch (error) {
    showToast(error.message)
    busy.value = false
  }
}

const importBoard = async (event) => {
  const [file] = event.target.files
  event.target.value = '' // so choosing the same file again still counts as a change
  if (!file) return
  const form = new FormData()
  form.append('file', file)
  form.append('color', color.value)
  form.append('time_zone', Intl.DateTimeFormat().resolvedOptions().timeZone)
  busy.value = importing.value = true
  try {
    const board = await api('POST', '/trello_imports', form)
    window.location.href = `/boards/${board.id}?trello=1`
  } catch (error) {
    showToast(error.message)
    busy.value = importing.value = false
  }
}
</script>

<style scoped>
form { display: grid; gap: 12px; justify-items: start; }
.actions { display: flex; flex-wrap: wrap; gap: 8px; }
</style>
