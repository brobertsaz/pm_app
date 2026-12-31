<template>
  <Modal class="card-dialog" :class="`tint-${list.color}`" :label="card.title" @close="close">
    <div class="body">
      <div class="head">
      <label class="visually-hidden" for="card-title">Title</label>
      <textarea id="card-title" v-model="title" class="title" rows="1" maxlength="500" @keydown.enter.prevent="$event.target.blur()" @blur="saveText"></textarea>
      </div>

      <div v-if="card.archived" class="notice away">
        <span>This card is in the archive.</span>
        <button class="btn" @click="restore">Put back on the board</button>
      </div>

      <div class="row">
        <label v-if="!card.archived">List
          <select class="input" :value="list.id" @change="moveTo(Number($event.target.value))">
            <option v-for="l in board.lists" :key="l.id" :value="l.id">{{ l.name }}</option>
          </select>
        </label>
        <label>Due date
          <input class="input" type="date" :value="card.due_on" @change="update({ due_on: $event.target.value || null })">
        </label>
        <label v-if="card.due_on">Repeats
          <select class="input" :value="card.repeats || ''" @change="update({ repeats: $event.target.value || null })">
            <option value="">Never</option>
            <option value="daily">Every day</option>
            <option value="weekdays">Every weekday</option>
            <option value="weekly">Every week</option>
            <option value="fortnightly">Every 2 weeks</option>
            <option value="monthly">Every month</option>
            <option value="yearly">Every year</option>
          </select>
        </label>
        <label v-if="board.uses_points" class="points">Points
          <input class="input" type="number" min="0" max="999" step="1" inputmode="numeric" :value="card.points" @change="setPoints">
        </label>
        <button v-if="!card.archived && !list.done && doneList" class="btn primary" @click="moveTo(doneList.id, 0)"><Icon name="check" />Mark done</button>
      </div>

      <section>
        <h3>People</h3>
        <div class="labels people">
          <label v-for="person in board.people" :key="person.id" :class="{ on: card.person_ids.includes(person.id) }">
            <input type="checkbox" class="visually-hidden" :checked="card.person_ids.includes(person.id)" @change="toggle('person_ids', person.id)">
            <Icon v-if="card.person_ids.includes(person.id)" name="check" />{{ person.name }}
          </label>
          <button v-if="board.me === board.owner_id" class="btn quiet" @click="$emit('invite')"><Icon name="plus" />Invite someone</button>
        </div>
      </section>

      <section>
        <h3>Labels</h3>
        <div class="labels">
          <label v-for="label in board.labels" :key="label.id" :class="[`tint-${label.color}`, { on: card.label_ids.includes(label.id) }]">
            <input type="checkbox" class="visually-hidden" :checked="card.label_ids.includes(label.id)" @change="toggle('label_ids', label.id)">
            <Icon v-if="card.label_ids.includes(label.id)" name="check" />{{ label.name }}
          </label>
          <button v-if="!addingLabel" class="btn quiet" @click="addingLabel = true"><Icon name="plus" />New label</button>
        </div>
        <form v-if="addingLabel" class="new-label" @submit.prevent="addLabel">
          <input v-model="labelName" class="input" maxlength="40" placeholder="Label name" aria-label="Label name" @vue:mounted="({ el }) => el.focus()">
          <ColorPicker v-model="labelColor" />
          <button class="btn" :disabled="!labelName.trim()">Add label</button>
        </form>
      </section>

      <section>
        <h3><label for="card-description">Description</label></h3>
        <textarea id="card-description" v-model="description" class="input" rows="4" :disabled="!details" placeholder="Notes, links, measurements" @blur="saveText"></textarea>
        <p v-if="theirs !== null" class="notice away" role="status"><span>Someone else changed this while you were writing. Saving yours replaces it.</span><button class="btn" @mousedown.prevent @click="useTheirs">Use theirs</button></p>
      </section>

      <p v-if="failed" class="is-late" role="alert">{{ failed }} <button class="btn" @click="load()">Try again</button></p>

      <template v-if="details">
        <section>
          <h3>Checklist <span v-if="details.checklist_items.length" class="muted">{{ card.checked }} of {{ card.checklist }}</span></h3>
          <ul>
            <li v-for="item in details.checklist_items" :key="item.id" class="item">
              <label><input type="checkbox" :checked="item.done" @change="toggleItem(item)"><span :class="{ done: item.done }">{{ item.title }}</span></label>
              <input v-if="item.due_on || dating === item.id" class="input step-date" type="date" :value="item.due_on" :aria-label="`Due date of ${item.title}`" @change="dateItem(item, $event.target.value || null)">
              <button v-else class="icon-btn" :aria-label="`Set a due date for ${item.title}`" @click="dating = item.id"><Icon name="calendar" /></button>
              <button class="icon-btn" :aria-label="`Remove ${item.title}`" @click="removeItem(item)"><Icon name="close" /></button>
            </li>
          </ul>
          <form class="inline" @submit.prevent="addItem">
            <input v-model="itemTitle" class="input" maxlength="300" placeholder="Add a step" aria-label="New checklist step">
            <button class="btn" :disabled="!itemTitle.trim()">Add</button>
          </form>
        </section>

        <section v-if="!card.archived">
          <h3>Waiting on</h3>
          <ul>
            <li v-for="b in details.blockers" :key="b.id" class="item">
              <a :href="`?card=${b.id}`" :class="{ done: !isUnfinished(b.id) }">{{ b.title }}</a>
              <span v-if="!isUnfinished(b.id)" class="muted">Finished</span>
              <button class="icon-btn" :aria-label="`Stop waiting on ${b.title}`" @click="removeBlocker(b)"><Icon name="close" /></button>
            </li>
          </ul>
          <select class="input" aria-label="Add a card that has to finish first" @change="addBlocker">
            <option value="">Choose a card that has to finish first</option>
            <optgroup v-for="l in board.lists.filter((l) => !l.done)" :key="l.id" :label="l.name">
              <option v-for="c in l.cards.filter((c) => c.id !== card.id && !card.blocker_ids.includes(c.id))" :key="c.id" :value="c.id">{{ c.title }}</option>
            </optgroup>
          </select>
        </section>

        <section>
          <h3>Files</h3>
          <ul v-if="pictures.length" class="pictures">
            <li v-for="file in pictures" :key="file.id">
              <a :href="`/files/${file.id}?inline=1`" target="_blank" rel="noopener"><img :src="`/files/${file.id}?inline=1`" :alt="file.name" loading="lazy"></a>
            </li>
          </ul>
          <ul>
            <li v-for="file in details.file_list" :key="file.id" class="item">
              <a :href="`/files/${file.id}`">{{ file.name }}</a>
              <span class="muted">{{ fileSize(file.size) }}</span>
              <template v-if="confirming === file"><button class="btn" @click="confirming = null">Keep</button><button class="btn danger" @click="removeFile(file)">Delete for good</button></template>
              <button v-else class="icon-btn" :aria-label="`Delete ${file.name}`" @click="confirming = file"><Icon name="close" /></button>
            </li>
          </ul>
          <label class="btn upload" :class="{ busy: uploading }">
            <input type="file" class="visually-hidden" multiple :disabled="uploading" @change="upload">{{ uploading ? 'Uploading' : 'Attach files' }}
          </label>
        </section>

        <section>
          <h3>Comments</h3>
          <form class="inline" @submit.prevent="addComment">
            <textarea ref="commentBox" v-model="comment" class="input" rows="1" :placeholder="board.people.length > 1 ? 'Write a comment, or @ to mention someone' : 'Write a comment'" aria-label="New comment" @input="lookBack" @click="lookBack" @keyup="lookBack"></textarea>
            <button class="btn" :disabled="!comment.trim()">Post</button>
          </form>
          <div v-if="mentionable.length" class="mentions" role="group" aria-label="Mention someone">
            <button v-for="person in mentionable" :key="person.id" type="button" class="btn" @click="mention(person)">{{ person.name }}</button>
          </div>
          <ul>
            <li v-for="c in details.comment_list" :key="c.id" class="comment">
              <p class="muted">{{ c.author }}, {{ when(c.created_at) }} <button v-if="c.user_id === board.me && confirming !== c" class="icon-btn" aria-label="Delete comment" @click="confirming = c"><Icon name="close" /></button></p>
              <p v-if="confirming === c" class="sure"><button class="btn" @click="confirming = null">Keep</button><button class="btn danger" @click="removeComment(c)">Delete for good</button></p>
              <p class="text">{{ c.body }}</p>
            </li>
          </ul>
        </section>
      </template>

      <button v-if="!card.archived" class="btn quiet archive" @click="archive">Archive card</button>
    </div>
  </Modal>
</template>

<script setup>
import { computed, nextTick, onMounted, ref, watch } from 'vue'
import api from '../lib/api'
import { showToast } from '../lib/toast'
import ColorPicker from './ColorPicker.vue'
import Icon from './Icon.vue'
import Modal from './Modal.vue'

// `card` is the board's own reactive card, so its face updates as this dialog edits it
const props = defineProps({
  card: { type: Object, required: true },
  list: { type: Object, required: true },
  board: { type: Object, required: true },
  // The card's details if the board already has them, or a promise for them
  ready: { type: Object, default: null }
})
const emit = defineEmits(['move', 'archived', 'restored', 'invite', 'close'])

const url = `/cards/${props.card.id}`
const known = props.ready instanceof Promise ? null : props.ready
const details = ref(known)
const failed = ref('')
const title = ref(props.card.title)
const description = ref(known?.description || '')
const addingLabel = ref(false)
const labelName = ref('')
const labelColor = ref('teal')
const itemTitle = ref('')
const comment = ref('')
const uploading = ref(false)
const dating = ref(null)
const confirming = ref(null)

const pictures = computed(() => details.value.file_list.filter((file) => file.image))
const doneList = computed(() => props.board.lists.find((l) => l.done))

const attempt = async (action) => {
  try {
    await action()
    return true
  } catch (error) {
    showToast(error.message)
    return false
  }
}

const load = async (pending) => {
  failed.value = ''
  try {
    details.value = await (pending || api('GET', url))
    description.value = details.value.description
  } catch (error) {
    failed.value = error.message
  }
}

// Someone else changed this card. What is being written here stays; everything else follows.
const theirs = ref(null)
watch(() => props.card.title, (now, before) => { if (title.value === before) title.value = now })
const catchUp = (fresh) => {
  if (!details.value) return // still loading
  const before = details.value.description
  if (description.value === before) {
    description.value = fresh.description
    if (fresh.description !== before) theirs.value = null
  } else if (fresh.description !== before && fresh.description !== description.value) theirs.value = fresh.description
  details.value = fresh
}
const useTheirs = () => {
  description.value = theirs.value
  theirs.value = null
  return saveText()
}
defineExpose({ catchUp })

const update = (changes) => attempt(async () => { Object.assign(props.card, await api('PATCH', url, { card: changes })) })

const setPoints = async ({ target }) => {
  // Emptied by hand, or not a number at all? Both read as ''
  const saved = target.validity.valid && await update({ points: target.value === '' ? null : Number(target.value) })
  if (!saved) target.value = props.card.points ?? ''
}

const saveText = async () => {
  const changes = {}
  if (!title.value.trim()) title.value = props.card.title
  if (title.value.trim() !== props.card.title) changes.title = title.value.trim()
  if (details.value && description.value !== details.value.description) changes.description = description.value
  if (!Object.keys(changes).length) return
  const previous = details.value?.description
  if ('description' in changes) details.value.description = changes.description // so closing doesn't send it twice
  if (!(await update(changes)) && details.value) details.value.description = previous
}

const close = () => {
  saveText() // Escape can close the dialog before the field loses focus
  emit('close')
}

const moveTo = (listId, index) => emit('move', props.card, listId, index ?? props.board.lists.find((l) => l.id === listId).cards.length)

const toggle = (field, id) => {
  const ids = props.card[field]
  return update({ [field]: ids.includes(id) ? ids.filter((i) => i !== id) : [...ids, id] })
}

const addLabel = () => attempt(async () => {
  const label = await api('POST', `/boards/${props.board.id}/labels`, { label: { name: labelName.value.trim(), color: labelColor.value } })
  props.board.labels.push(label)
  labelName.value = ''
  addingLabel.value = false
  await toggle('label_ids', label.id)
})

const recount = () => {
  const { checklist_items: items, comment_list, file_list } = details.value
  Object.assign(props.card, { checklist: items.length, checked: items.filter((i) => i.done).length, comments: comment_list.length, files: file_list.length })
}

const addItem = () => attempt(async () => {
  details.value.checklist_items.push(await api('POST', `${url}/checklist_items`, { checklist_item: { title: itemTitle.value.trim() } }))
  itemTitle.value = ''
  recount()
})

const toggleItem = async (item) => {
  item.done = !item.done
  recount()
  if (await attempt(() => api('PATCH', `/checklist_items/${item.id}`, { checklist_item: { done: item.done } }))) return
  item.done = !item.done
  recount()
}

const removeFrom = (key, path) => (record) => attempt(async () => {
  await api('DELETE', `/${path}/${record.id}`)
  details.value[key] = details.value[key].filter((r) => r.id !== record.id)
  recount()
})
const removeItem = async (item) => {
  if (!(await removeFrom('checklist_items', 'checklist_items')(item))) return
  showToast('Step removed', () => attempt(async () => {
    const { title, done, due_on } = item
    details.value.checklist_items.push(await api('POST', `${url}/checklist_items`, { checklist_item: { title, done, due_on } }))
    recount()
  }))
}
const dateItem = (item, due_on) => attempt(async () => {
  await api('PATCH', `/checklist_items/${item.id}`, { checklist_item: { due_on } })
  item.due_on = due_on
  dating.value = null
})

const isUnfinished = (id) => props.board.lists.some((l) => !l.done && l.cards.some((c) => c.id === id))
const changeBlockers = (method, path, body) => attempt(async () => {
  const { blockers, blocker_ids } = await api(method, `${url}/blocks${path}`, body)
  details.value.blockers = blockers
  props.card.blocker_ids = blocker_ids
})
const addBlocker = ({ target }) => {
  const blocker_id = Number(target.value)
  target.value = ''
  if (blocker_id) changeBlockers('POST', '', { blocker_id })
}
const removeBlocker = (blocker) => changeBlockers('DELETE', `/${blocker.id}`)
const removeFile = removeFrom('file_list', 'files')
const removeComment = removeFrom('comment_list', 'comments')

// Typing @ and the start of a name offers the people it could be
const commentBox = ref(null)
const written = ref('') // what comes before the cursor
const lookBack = ({ target }) => { written.value = target.value.slice(0, target.selectionStart) }
const mentionable = computed(() => {
  const typed = /(?:^|\s)@([^\n@]*)$/.exec(written.value)?.[1].toLowerCase()
  return typed === undefined ? [] : props.board.people.filter((p) => p.id !== props.board.me && p.name.toLowerCase().startsWith(typed))
})
const mention = async (person) => {
  const rest = comment.value.slice(written.value.length)
  written.value = `${written.value.slice(0, written.value.lastIndexOf('@'))}@${person.name} `
  comment.value = written.value + rest
  await nextTick()
  commentBox.value.focus()
  commentBox.value.setSelectionRange(written.value.length, written.value.length)
}

const addComment = () => attempt(async () => {
  details.value.comment_list.unshift(await api('POST', `${url}/comments`, { comment: { body: comment.value.trim() } }))
  comment.value = written.value = ''
  recount()
})

const upload = async ({ target }) => {
  uploading.value = true
  await attempt(async () => {
    for (const file of [...target.files]) {
      const body = new FormData()
      body.append('file', file)
      details.value.file_list.push(await api('POST', `${url}/files`, body))
      recount()
    }
  })
  target.value = ''
  uploading.value = false
}

const restore = () => attempt(async () => {
  await saveText()
  await api('POST', `${url}/restore`)
  emit('restored')
})

const archive = () => attempt(async () => {
  await saveText()
  await api('POST', `${url}/archive`)
  emit('archived', props.card)
})

const fileSize = (bytes) => bytes < 1024 * 1024 ? `${Math.max(1, Math.round(bytes / 1024))} KB` : `${(bytes / 1024 / 1024).toFixed(1)} MB`
const when = (time) => new Date(time).toLocaleString('en-US', { month: 'short', day: 'numeric', hour: 'numeric', minute: '2-digit' })

onMounted(() => { if (!known) load(props.ready) })
</script>

<style scoped>
.body { display: grid; gap: 24px; }
h3 { margin-bottom: 8px; }
h3 .muted { margin-left: 6px; font: 400 0.9375rem var(--font-body); letter-spacing: 0; }
.head { margin: -24px -24px 0; padding: 20px 24px 22px; background: var(--tint); color: var(--on-tint); }
.head :focus-visible { outline-color: var(--on-tint); }
.title { field-sizing: content; width: calc(100% - 44px); margin: -4px 0 -8px -8px; padding: 4px 8px; border: 1px solid transparent; border-radius: 8px; background: none; color: inherit; font: 700 1.375rem/1.25 var(--font-display); letter-spacing: -0.02em; resize: none; }
.title:hover { border-color: color-mix(in oklab, var(--on-tint) 40%, transparent); }
.row { display: flex; flex-wrap: wrap; align-items: flex-end; gap: 12px; }
.row label { flex: 1 1 150px; font-size: 0.9375rem; font-weight: 500; }
.row .points { flex: 0 1 90px; }
.row .input { margin-top: 4px; font-size: 1rem; font-weight: 400; }
.labels { display: flex; flex-wrap: wrap; align-items: center; gap: 6px; }
.labels label { display: inline-flex; align-items: center; gap: 4px; min-height: 36px; padding: 0 12px; border-radius: 8px; background: color-mix(in oklab, var(--tint) 35%, var(--surface)); font-weight: 500; cursor: pointer; }
.labels label.on { background: var(--tint); color: var(--on-tint); }
.labels label:has(:focus-visible) { outline: 2px solid var(--accent); outline-offset: 2px; }
.people label { background: var(--sunken); }
.people label.on { background: var(--accent-soft); color: var(--ink); }
.new-label { display: flex; flex-wrap: wrap; align-items: center; gap: 12px; margin-top: 12px; }
.new-label .input { flex: 1 1 160px; }
.away { display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: 8px; margin: 0; }
.input + .away { margin-top: 8px; }
.step-date { flex: none; width: 150px; min-height: 36px; padding: 4px 8px; }
.sure { display: flex; gap: 8px; margin: 4px 0 8px; }
.item { display: flex; align-items: center; gap: 8px; min-height: 40px; }
.item label { flex: 1; display: flex; align-items: center; gap: 10px; min-width: 0; padding: 6px 0; cursor: pointer; }
.item label span, .item a { overflow-wrap: anywhere; }
.item a { flex: 1; }
.pictures { display: grid; grid-template-columns: repeat(auto-fill, minmax(140px, 1fr)); gap: 8px; margin-bottom: 8px; }
.pictures a { display: block; border-radius: 8px; }
.pictures img { display: block; width: 100%; height: 110px; border: 1px solid var(--rule); border-radius: 8px; background: var(--paper); object-fit: cover; }
.done { color: var(--muted); text-decoration: line-through; }
.inline { display: flex; align-items: flex-start; gap: 8px; margin-top: 4px; }
.inline .input { field-sizing: content; min-width: 0; }
.upload { position: relative; }
.upload.busy { opacity: 0.6; }
.upload:has(:focus-visible) { outline: 2px solid var(--accent); outline-offset: 2px; }
.mentions { display: flex; flex-wrap: wrap; gap: 8px; margin-top: 8px; }
.comment { padding-top: 12px; }
.comment .muted { display: flex; align-items: center; font-size: 0.875rem; }
.text { white-space: pre-wrap; overflow-wrap: anywhere; }
.archive { justify-self: start; margin: 0 0 -8px -16px; color: var(--muted); }
</style>
