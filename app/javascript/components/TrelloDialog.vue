<template>
  <Modal label="Files from Trello" @close="$emit('close')">
    <div class="body">
      <h2>Files from Trello</h2>

      <template v-if="progress.state === 'running'">
        <p role="status">{{ progress.total ? `Checked ${progress.done} of ${progress.total} cards.` : 'Starting.' }} Added {{ added }}.</p>
        <progress :value="progress.done" :max="progress.total || 1" aria-label="Cards checked"></progress>
        <p class="muted">You can close this and keep working. Leave the app running until it finishes.</p>
      </template>

      <template v-else>
        <p v-if="progress.state === 'done'" role="status">Finished. Added {{ added }}.{{ progress.missed ? ` ${progress.missed} couldn’t be fetched; their links are still in the card descriptions.` : '' }}</p>
        <p v-else>A Trello export has links to files, not the files, and only recent comments. Connect to Trello to bring the rest over.</p>
        <p v-if="progress.error" class="is-late" role="alert">{{ progress.error }}</p>

        <form v-if="progress.state !== 'done' || progress.missed" @submit.prevent="start">
          <details open>
            <summary>How to get your key and token</summary>
            <ol>
              <li>Open <a href="https://trello.com/power-ups/admin" target="_blank" rel="noopener">Trello’s Power-Up page</a>, signed in as someone who can see this board, and create a new app.</li>
              <li>Choose <strong>My app doesn’t use Power-up capabilities</strong>. Name it {{ product }}, pick your workspace, and enter your own email and name. Only you will use it.</li>
              <li>Once it’s created, choose <strong>Trello Auth</strong> in the menu on the left. If you land on OAuth 2.0, skip that page.</li>
              <li>Copy the <strong>API key</strong>, not the secret, and paste it below.</li>
              <li>Choose <strong>Get a token from Trello</strong> below, then <strong>Allow</strong>. Copy the token Trello shows you and paste it in.</li>
            </ol>
          </details>
          <div>
            <label for="trello-key">API key</label>
            <input id="trello-key" v-model.trim="key" class="input" autocomplete="off" spellcheck="false">
          </div>
          <div>
            <label for="trello-token">Token</label>
            <input id="trello-token" v-model.trim="token" class="input" type="password" autocomplete="off">
            <p class="muted">
              <a v-if="key" :href="tokenUrl" target="_blank" rel="noopener">Get a token from Trello</a><template v-else>Enter the key first to get a token</template>. It can only read, and stops working after a day.
            </p>
          </div>
          <p v-if="error" class="is-late" role="alert">{{ error }}</p>
          <button class="btn primary" :disabled="!key || !token || busy">{{ busy ? 'Connecting' : 'Bring everything over' }}</button>
          <p class="muted">The key and token go only to Trello and aren’t saved.</p>
        </form>
      </template>
    </div>
  </Modal>
</template>

<script setup>
import { computed, onMounted, onUnmounted, ref } from 'vue'
import api from '../lib/api'
import Modal from './Modal.vue'

const props = defineProps({ board: { type: Object, required: true } })
const emit = defineEmits(['changed', 'close'])

const url = `/boards/${props.board.id}/trello_download`
const progress = ref(props.board.trello)
const key = ref('')
const token = ref('')
const error = ref('')
const busy = ref(false)
let timer

const count = (n, word) => `${n || 0} ${word}${n === 1 ? '' : 's'}`
const added = computed(() => `${count(progress.value.files, 'file')} and ${count(progress.value.comments, 'comment')}`)
const product = document.querySelector('meta[name="application-name"]').content
const tokenUrl = computed(() => `https://trello.com/1/authorize?${new URLSearchParams({ expiration: '1day', scope: 'read', response_type: 'token', name: product, key: key.value })}`)

const watch = () => { timer = setTimeout(refresh, 1500) }
const refresh = async () => {
  try {
    progress.value = await api('GET', url)
    if (progress.value.state !== 'running') return emit('changed')
  } catch { /* the next try may get through */ }
  watch()
}

const start = async () => {
  busy.value = true
  error.value = ''
  try {
    progress.value = await api('POST', url, { trello_key: key.value, trello_token: token.value })
    key.value = token.value = ''
    watch()
  } catch (e) {
    error.value = e.message
  }
  busy.value = false
}

onMounted(() => { if (progress.value.state === 'running') refresh() })
onUnmounted(() => clearTimeout(timer))
</script>

<style scoped>
.body, form { display: grid; gap: 16px; }
form { justify-items: start; }
form > div { width: 100%; }
summary { width: fit-content; font-weight: 500; cursor: pointer; }
ol { display: grid; gap: 8px; margin: 12px 0 0; padding-left: 24px; list-style: decimal; }
label { font-weight: 500; }
.input { margin: 4px 0; }
progress { width: 100%; accent-color: var(--accent); }
</style>
