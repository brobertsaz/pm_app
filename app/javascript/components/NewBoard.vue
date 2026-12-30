<template>
  <form @submit.prevent="create">
    <label class="visually-hidden" for="new-board">Board name</label>
    <input id="new-board" v-model="name" class="input" maxlength="80" placeholder="Name your board, like Kitchen remodel" autocomplete="off">
    <ColorPicker v-model="color" />
    <button class="btn primary" :disabled="!name.trim() || busy">Create board</button>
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
</script>

<style scoped>
form { display: grid; gap: 12px; justify-items: start; }
</style>
