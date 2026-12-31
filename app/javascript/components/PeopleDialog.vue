<template>
  <Modal label="People" @close="close">
    <div class="body">
      <h2>People on {{ board.name }}</h2>
      <ul>
        <li v-for="person in board.people" :key="person.id">
          <People :people="[person]" />
          <input v-if="person.id === board.me" v-model="name" class="input" maxlength="60" aria-label="Your name" autocomplete="name" @blur="saveName" @keydown.enter="$event.target.blur()">
          <span v-else class="name">{{ person.name }}</span>
          <span v-if="person.id === board.owner_id" class="muted">Owner</span>
          <template v-else-if="confirming === person.id">
            <button class="btn" @click="confirming = null">Keep</button>
            <button class="btn danger" @click="remove(person)">{{ person.id === board.me ? 'Leave board' : 'Remove' }}</button>
          </template>
          <button v-else-if="person.id === board.me" class="btn" @click="confirming = person.id">Leave</button>
          <button v-else-if="owner" class="icon-btn" :aria-label="`Remove ${person.name}`" @click="confirming = person.id"><Icon name="close" /></button>
          <p v-if="confirming === person.id" class="muted sure">{{ person.id === board.me ? 'You' : 'They' }} come off every card here. Comments stay.{{ owner && board.invite ? ' The invite link stops working.' : '' }}</p>
        </li>
      </ul>

      <section v-if="owner">
        <h3>Invite people</h3>
        <form v-if="board.emails" class="link" @submit.prevent="email">
          <input v-model="to" type="email" class="input" required maxlength="254" aria-label="Their email address" placeholder="name@example.com" autocomplete="off">
          <button class="btn primary" :disabled="sending">Send invite</button>
        </form>
        <template v-if="board.invite">
          <div class="link">
            <input ref="link" class="input" readonly :value="board.invite.url" aria-label="Invite link" @focus="$event.target.select()">
            <button class="btn" :class="{ primary: !board.emails }" @click="copy">Copy link</button>
          </div>
          <p class="muted">Anyone with this link can join this board and change its cards. It works until {{ until }}.</p>
          <button class="btn quiet off" @click="closeInvite">Turn off link</button>
        </template>
        <button v-else class="btn" :class="{ primary: !board.emails }" @click="openInvite">Make an invite link</button>
      </section>
    </div>
  </Modal>
</template>

<script setup>
import { computed, ref } from 'vue'
import api from '../lib/api'
import { showToast } from '../lib/toast'
import Icon from './Icon.vue'
import Modal from './Modal.vue'
import People from './People.vue'

const props = defineProps({ board: { type: Object, required: true } })
const emit = defineEmits(['close'])

const url = `/boards/${props.board.id}`
const owner = computed(() => props.board.me === props.board.owner_id)
const me = computed(() => props.board.people.find((p) => p.id === props.board.me))
const name = ref(me.value.name)
const confirming = ref(null)
const link = ref(null)
const to = ref('')
const sending = ref(false)
const until = computed(() => new Date(props.board.invite.until).toLocaleDateString('en-US', { weekday: 'long', month: 'long', day: 'numeric' }))

const attempt = async (action) => {
  try { await action() } catch (error) { showToast(error.message) }
}

const saveName = () => {
  const value = name.value.trim()
  if (!value || value === me.value.name) {
    name.value = me.value.name
    return
  }
  return attempt(async () => {
    await api('PATCH', '/profile', { user: { name: value } })
    me.value.name = value
  })
}

const close = () => {
  saveName() // Escape can close the dialog before the field loses focus
  emit('close')
}

const openInvite = () => attempt(async () => { props.board.invite = await api('POST', `${url}/invite`) })
const closeInvite = () => attempt(async () => {
  await api('DELETE', `${url}/invite`)
  props.board.invite = null
})

const email = async () => {
  sending.value = true
  await attempt(async () => {
    props.board.invite = await api('POST', `${url}/invite/email`, { email: to.value })
    showToast(`Invite sent to ${to.value}`)
    to.value = ''
  })
  sending.value = false
}

const copy = async () => {
  try {
    await navigator.clipboard.writeText(props.board.invite.url)
    showToast('Link copied')
  } catch {
    link.value.focus() // selects it, ready to copy by hand
    showToast('Press Ctrl+C or ⌘C to copy')
  }
}

const remove = (person) => attempt(async () => {
  await api('DELETE', `${url}/people/${person.id}`)
  if (person.id === props.board.me) {
    window.location.href = '/boards'
    return
  }
  props.board.people.splice(props.board.people.indexOf(person), 1)
  props.board.lists.forEach((l) => l.cards.forEach((c) => { c.person_ids = c.person_ids.filter((id) => id !== person.id) }))
  props.board.invite = null
})
</script>

<style scoped>
.body { display: grid; gap: 24px; }
h2 { padding-right: 44px; overflow-wrap: anywhere; }
h3 { margin-bottom: 8px; }
li { display: flex; flex-wrap: wrap; align-items: center; gap: 8px 12px; min-height: 56px; padding: 6px 0; }
li .input, .name { flex: 1 1 140px; min-width: 0; overflow-wrap: anywhere; }
.sure { flex-basis: 100%; }
.link { display: flex; gap: 8px; margin-bottom: 8px; }
.link .input { flex: 1; min-width: 0; }
.link .btn { flex: none; }
.off { margin: 8px 0 0 -16px; }
</style>
