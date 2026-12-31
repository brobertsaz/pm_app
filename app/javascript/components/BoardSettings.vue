<template>
  <Modal label="Board settings" @close="close">
    <div class="body">
      <h2>Board settings</h2>
      <label>Name <input v-model="name" class="input" maxlength="80" @blur="saveName" @keydown.enter="$event.target.blur()"></label>
      <div><h3>Colour</h3><ColorPicker :model-value="board.color" @update:model-value="update({ color: $event })" /></div>

      <label class="check"><input type="checkbox" :checked="board.uses_points" @change="update({ uses_points: $event.target.checked })"> Estimate cards in points</label>

      <div>
        <h3>Labels</h3>
        <p v-if="!board.labels.length" class="muted">Add labels from any card, then rename or recolour them here.</p>
        <ul>
          <li v-for="label in board.labels" :key="label.id">
            <input class="input" :value="label.name" maxlength="40" :aria-label="`Name of label ${label.name}`" @change="updateLabel(label, { name: $event.target.value.trim() || label.name })">
            <ColorPicker :model-value="label.color" @update:model-value="updateLabel(label, { color: $event })" />
            <button class="icon-btn" :aria-label="`Delete label ${label.name}`" @click="removeLabel(label)"><Icon name="close" /></button>
          </li>
        </ul>
      </div>

      <div v-if="board.slack">
        <h3>Slack</h3>
        <template v-if="board.slack.channel">
          <p>New cards are posted to <strong>#{{ board.slack.channel }}</strong></p>
          <button class="btn" @click="stopPosting">Stop posting</button>
        </template>
        <form v-else class="slack" @submit.prevent="startPosting">
          <label>Post new cards to a channel <input v-model="channel" class="input" placeholder="#projects" autocomplete="off" required></label>
          <button class="btn" :disabled="posting">Start posting</button>
          <p class="muted">Everyone in the channel can read their titles.</p>
        </form>
      </div>

      <div>
        <h3>Keep a copy</h3>
        <p class="muted">Every card, comment and file, archived ones too, in one zip. A board with many files takes a moment to start.</p>
        <a class="btn" :href="`${url}/export`" download>Download board</a>
      </div>

      <div v-if="board.me === board.owner_id" class="delete">
        <button v-if="!confirming" class="btn quiet" @click="confirming = true">Delete board</button>
        <template v-else>
          <p>This deletes the board and all its lists, cards and files. It can’t be undone.</p>
          <button class="btn" @click="confirming = false">Keep it</button>
          <button class="btn danger" @click="remove">Delete {{ board.name }}</button>
        </template>
      </div>
    </div>
  </Modal>
</template>

<script setup>
import { ref } from 'vue'
import api from '../lib/api'
import { showToast } from '../lib/toast'
import ColorPicker from './ColorPicker.vue'
import Icon from './Icon.vue'
import Modal from './Modal.vue'

const props = defineProps({ board: { type: Object, required: true } })
const emit = defineEmits(['close'])

const name = ref(props.board.name)
const confirming = ref(false)
const url = `/boards/${props.board.id}`

const attempt = async (action) => {
  try { await action() } catch (error) { showToast(error.message) }
}

const update = (changes) => attempt(async () => {
  await api('PATCH', url, { board: changes })
  Object.assign(props.board, changes)
})

const channel = ref('')
const posting = ref(false)
const startPosting = async () => {
  posting.value = true
  await attempt(async () => {
    props.board.slack = await api('PATCH', `${url}/slack_channel`, { channel: channel.value })
    channel.value = ''
  })
  posting.value = false
}
const stopPosting = () => attempt(async () => {
  await api('DELETE', `${url}/slack_channel`)
  props.board.slack = { channel: null }
})

const saveName = () => {
  const value = name.value.trim()
  if (value && value !== props.board.name) return update({ name: value })
  name.value = props.board.name
}

const close = () => {
  saveName()
  emit('close')
}

const updateLabel = (label, changes) => attempt(async () => Object.assign(label, await api('PATCH', `/labels/${label.id}`, { label: changes })))

const removeLabel = (label) => attempt(async () => {
  await api('DELETE', `/labels/${label.id}`)
  props.board.labels.splice(props.board.labels.indexOf(label), 1)
})

const remove = () => attempt(async () => {
  await api('DELETE', url)
  window.location.href = '/boards'
})
</script>

<style scoped>
.body { display: grid; gap: 24px; }
label .input { margin-top: 4px; font-weight: 400; }
.body > label { font-weight: 500; }
.check { display: flex; align-items: center; gap: 10px; min-height: 40px; }
h3 { margin-bottom: 8px; }
.slack { display: grid; justify-items: start; gap: 8px; }
li { display: flex; flex-wrap: wrap; align-items: center; gap: 8px; padding: 8px 0; }
li .input { flex: 1 1 140px; }
.delete { display: flex; flex-wrap: wrap; gap: 8px; }
.delete p { flex-basis: 100%; }
.delete .quiet { margin-left: -16px; color: var(--error); }
</style>
