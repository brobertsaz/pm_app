<template>
  <div class="page" :class="`tint-${board.color}`" :style="{ viewTransitionName: `board-${board.id}` }">
    <header>
      <h1>{{ board.name }}</h1>
      <button v-if="board.trello && (board.trello.state !== 'done' || board.trello.missed)" class="btn" @click="panel = 'trello'">Files from Trello</button>
      <button class="btn" @click="panel = 'people'"><People v-if="shared" :people="board.people" />{{ shared ? 'People' : 'Invite' }}</button>
      <button class="btn" :aria-expanded="filtering" @click="toggleFilter">Filter</button>
      <button class="btn" @click="panel = 'progress'">Progress</button>
      <button class="btn" @click="panel = 'settings'">Board settings</button>
      <button class="btn" @click="panel = 'archive'">Archive</button>
    </header>

    <form v-if="filtering" class="filters" role="search" aria-label="Filter this board" @submit.prevent>
      <input v-model="filter.text" class="input" type="search" placeholder="Words in the title" aria-label="Words in the title" @vue:mounted="({ el }) => el.focus()">
      <select v-model="filter.label" class="input" aria-label="Label">
        <option :value="null">Any label</option>
        <option v-for="label in board.labels" :key="label.id" :value="label.id">{{ label.name }}</option>
      </select>
      <select v-if="shared" v-model="filter.person" class="input" aria-label="Person">
        <option :value="null">Anyone</option>
        <option v-for="person in board.people" :key="person.id" :value="person.id">{{ person.name }}{{ person.id === board.me ? ' (you)' : '' }}</option>
        <option :value="0">Nobody yet</option>
      </select>
      <select v-model="filter.when" class="input" aria-label="Due date">
        <option :value="null">Any date</option>
        <option value="late">Late</option>
        <option value="week">Due in the next 7 days</option>
        <option value="none">No due date</option>
        <option value="waiting">Waiting on another card</option>
      </select>
      <span class="muted" role="status">{{ total - hidden.size }} of {{ total }} cards</span>
    </form>

    <div ref="listsEl" class="lists">
      <section v-for="(list, index) in board.lists" :key="list.id" class="list" :class="[`tint-${list.color}`, { folded: list.collapsed }]" :data-list="list.id">
        <button v-if="list.collapsed" class="unfold" :aria-label="`Unfold ${list.name}, ${list.cards.length} cards`" @click="fold(list, false)">
          <span class="muted">{{ shown(list).length }}</span><strong>{{ list.name }}</strong>
        </button>
        <template v-else>
        <div class="list-head">
          <input v-if="renaming === list.id" class="input" :value="list.name" maxlength="80" aria-label="List name" @vue:mounted="({ el }) => el.select()" @keydown.enter="$event.target.blur()" @keydown.esc="renaming = null" @blur="renameList(list, $event.target.value)">
          <h2 v-else title="Drag to reorder" @click="renaming = list.id">{{ list.name }}</h2>
          <span class="muted" :aria-label="`${shown(list).length} cards`">{{ shown(list).length }}</span>
          <span v-if="board.uses_points" class="muted points">{{ pointsOf(shown(list)) }} pts</span>
          <Menu :label="`${list.name} list options`">
            <button @click="renaming = list.id">Rename</button>
            <button :disabled="index === 0" @click="moveList(index, index - 1)">Move left</button>
            <button :disabled="index === board.lists.length - 1" @click="moveList(index, index + 1)">Move right</button>
            <button @click="fold(list, true)">Fold to the side</button>
            <button :disabled="list.cards.length < 2" @click="sort(list, 'due_on')">Sort by due date</button>
            <button :disabled="list.cards.length < 2" @click="sort(list, 'title')">Sort by title</button>
            <button :disabled="!shown(list).length || board.lists.length < 2" @click="gathering = list">Move {{ count(shown(list)) }}</button>
            <button :disabled="!shown(list).length" @click="archiveCards(list)">Archive {{ count(shown(list)) }}</button>
            <button :disabled="list.done" @click="finishIn(list)">{{ list.done ? 'Finished cards go here' : 'Use for finished cards' }}</button>
            <button :disabled="list.done" @click="archiveList(list)">Archive list</button>
            <ColorPicker class="list-color" :model-value="list.color" @click.stop @update:model-value="recolor(list, $event)" />
          </Menu>
        </div>

        <ul class="cards" :data-list="list.id">
          <li v-for="card in list.cards" v-show="!hidden.has(card.id)" :key="card.id" class="card" :data-card="card.id" :style="{ viewTransitionName: morphing === card.id && openId !== card.id ? 'card' : null }" @pointerenter="prepare(card.id)">
            <div v-if="card.label_ids.length" class="labels">
              <span v-for="label in labelsOf(card)" :key="label.id" :class="`tint-${label.color}`">{{ label.name }}</span>
            </div>
            <a :href="`?card=${card.id}`" draggable="false" @click.prevent="openCard(card.id)">{{ card.title }}</a>
            <p v-if="card.due_on || card.person_ids.length || waitingOn(card) || card.described || card.checklist || card.comments || card.files || estimated(card)" class="facts">
              <span v-if="card.due_on" class="due-chip" :class="dueTone(card.due_on, list.done)"><Icon v-if="list.done" name="check" />{{ dueLabel(card.due_on, list.done) }}</span>
              <span v-if="estimated(card)">{{ card.points }} {{ card.points === 1 ? 'pt' : 'pts' }}</span>
              <span v-if="card.repeats" title="Repeats"><Icon name="repeat" /><span class="visually-hidden">Repeats</span></span>
              <span v-if="waitingOn(card) && !list.done"><Icon name="wait" />Waiting on {{ waitingOn(card) }}</span>
              <span v-if="card.described" title="Has a description"><Icon name="text" /><span class="visually-hidden">Has a description</span></span>
              <span v-if="card.checklist" title="Checklist"><Icon name="check" />{{ card.checked }}/{{ card.checklist }}</span>
              <span v-if="card.comments" title="Comments"><Icon name="comment" />{{ card.comments }}</span>
              <span v-if="card.files" title="Files"><Icon name="file" />{{ card.files }}</span>
              <People v-if="card.person_ids.length" class="on-it" :people="peopleOn(card)" />
            </p>
          </li>
        </ul>

        <form v-if="adding === list.id" class="composer" @submit.prevent="addCard(list)">
          <textarea v-model="title" class="input" rows="2" maxlength="500" placeholder="What needs doing?" aria-label="Card title" @vue:mounted="({ el }) => el.focus()" @keydown.enter.exact.prevent="addCard(list)" @keydown.esc="adding = null"></textarea>
          <button class="btn primary">Add card</button>
          <button type="button" class="btn quiet" @click="adding = null">Close</button>
        </form>
        <button v-else class="btn quiet add" @click="startAdding(list)"><Icon name="plus" />Add a card</button>
        </template>
      </section>

      <form class="new-list" @submit.prevent="addList">
        <input v-model="listName" class="input" placeholder="Add a list" aria-label="New list name" maxlength="80" autocomplete="off">
        <button v-if="listName.trim()" class="btn primary">Add list</button>
      </form>
    </div>

    <CardDialog v-if="opened" ref="dialog" :key="opened.card.id" :card="opened.card" :list="opened.list" :board="board" :ready="details" @move="moveCard" @archived="removeCard" @restored="bringBack" @invite="invite" @close="openCard(null)" />
    <BoardSettings v-if="panel === 'settings'" :board="board" @close="panel = null" />
    <PeopleDialog v-if="panel === 'people'" :board="board" @close="panel = null" />
    <ArchiveDialog v-if="panel === 'archive'" :board-id="board.id" @restored="reload" @open="openArchived" @close="panel = null" />
    <ProgressDialog v-if="panel === 'progress'" :board="board" @open="openArchived" @close="panel = null" />
    <Modal v-if="gathering" label="Move cards" @close="gathering = null">
      <form class="gather" @submit.prevent="moveCards(gathering, listById(Number($event.target.elements.to.value)))">
        <h2>Move {{ count(shown(gathering)) }} from {{ gathering.name }}</h2>
        <label>To <select name="to" class="input"><option v-for="l in board.lists.filter((l) => l !== gathering)" :key="l.id" :value="l.id">{{ l.name }}</option></select></label>
        <button class="btn primary">Move</button>
      </form>
    </Modal>
    <TrelloDialog v-if="panel === 'trello'" :board="board" @changed="reload" @close="closeTrello" />
    <Toast />
  </div>
</template>

<script setup>
import { computed, nextTick, onMounted, onUnmounted, onUpdated, reactive, ref, shallowRef, watchEffect } from 'vue'
import Sortable from 'sortablejs'
import api, { saves, saving } from '../lib/api'
import { daysUntil, dueLabel, dueTone } from '../lib/dates'
import { watchBoard } from '../lib/live'
import { arrive, carry, jiggleAround, morph, slide, still } from '../lib/motion'
import { showToast } from '../lib/toast'
import ArchiveDialog from './ArchiveDialog.vue'
import BoardSettings from './BoardSettings.vue'
import CardDialog from './CardDialog.vue'
import ColorPicker from './ColorPicker.vue'
import Icon from './Icon.vue'
import Menu from './Menu.vue'
import Modal from './Modal.vue'
import People from './People.vue'
import PeopleDialog from './PeopleDialog.vue'
import ProgressDialog from './ProgressDialog.vue'
import Toast from './Toast.vue'
import TrelloDialog from './TrelloDialog.vue'

const props = defineProps({ board: { type: Object, required: true }, linked: { type: Object, default: null } })

const board = ref(props.board)
watchEffect(() => document.body.style.setProperty('--board', `var(--${board.value.color})`))
const listsEl = ref(null)
const adding = ref(null)
const title = ref('')
const listName = ref('')
const renaming = ref(null)
const gathering = ref(null)
// An import lands here with the next step open
const panel = ref(board.value.trello && new URLSearchParams(window.location.search).has('trello') ? 'trello' : null)

const cardFromUrl = () => Number(new URLSearchParams(window.location.search).get('card')) || null
const openId = ref(cardFromUrl())
// An open card that is in the archive, so not on any list here
const outside = ref(props.linked?.archived ? props.linked : null)

const opened = computed(() => {
  for (const list of board.value.lists) {
    const card = list.cards.find((c) => c.id === openId.value)
    if (card) return { card, list }
  }
  return outside.value?.id === openId.value && outside.value ? { card: outside.value, list: outside.value.list } : null
})

const labelsOf = (card) => board.value.labels.filter((l) => card.label_ids.includes(l.id))
const shared = computed(() => board.value.people.length > 1)
const peopleOn = (card) => board.value.people.filter((p) => card.person_ids.includes(p.id))
const listById = (id) => board.value.lists.find((l) => l.id === id)
const count = (cards) => `${cards.length} ${cards.length === 1 ? 'card' : 'cards'}`

const estimated = (card) => board.value.uses_points && card.points !== null
const pointsOf = (cards) => cards.reduce((sum, c) => sum + (c.points || 0), 0)

// How many unfinished cards this one is waiting for
const unfinished = computed(() => new Set(board.value.lists.filter((l) => !l.done).flatMap((l) => l.cards.map((c) => c.id))))
const waitingOn = (card) => card.blocker_ids.filter((id) => unfinished.value.has(id)).length

const filtering = ref(false)
const filter = reactive({ text: '', label: null, person: null, when: null })
const clearFilter = () => Object.assign(filter, { text: '', label: null, person: null, when: null })
const toggleFilter = () => {
  filtering.value = !filtering.value
  clearFilter()
}
const matches = (card) => {
  const days = card.due_on && daysUntil(card.due_on)
  const when = { late: days !== null && days < 0, week: days !== null && days >= 0 && days <= 7, none: days === null, waiting: waitingOn(card) > 0 }
  return filter.text.toLowerCase().split(/\s+/).every((word) => card.title.toLowerCase().includes(word)) &&
    (!filter.label || card.label_ids.includes(filter.label)) &&
    (filter.person === null || (filter.person ? card.person_ids.includes(filter.person) : !card.person_ids.length)) && (!filter.when || when[filter.when])
}
// Filtered cards stay in the page, only unseen, so dragging among the rest still lands in the right place
const total = computed(() => board.value.lists.reduce((sum, l) => sum + l.cards.length, 0))
const hidden = computed(() => new Set(filtering.value ? board.value.lists.flatMap((l) => l.cards.filter((c) => !matches(c)).map((c) => c.id)) : []))
const shown = (list) => list.cards.filter((c) => !hidden.value.has(c.id))

// The card that is growing into the dialog, or shrinking back from it
const morphing = ref(null)
const details = shallowRef(props.linked)

// Pointing at a card starts loading it, so the dialog usually opens complete
let prepared = {}
const prepare = (id) => {
  if (prepared.id === id && Date.now() - prepared.at < 3000) return prepared.request
  const request = api('GET', `/cards/${id}`)
  request.catch(() => { prepared = {} }) // the dialog reports it if it is still wanted
  prepared = { id, request, at: Date.now() }
  return request
}

const openCard = async (id) => {
  if (id) {
    const request = prepare(id)
    prepared = {} // edits in the dialog would make it out of date
    const loaded = await Promise.race([request.catch(() => null), new Promise((resolve) => setTimeout(resolve, 150))])
    details.value = loaded || request
  }
  morphing.value = id || openId.value
  await nextTick()
  const mine = morphing.value
  morph(() => { openId.value = id }).then(() => { if (morphing.value === mine) morphing.value = null })
  window.history.replaceState(null, '', id ? `?card=${id}` : window.location.pathname)
}

const openArchived = async (id) => {
  try {
    outside.value = details.value = await api('GET', `/cards/${id}`)
    panel.value = null
    openId.value = id
    window.history.replaceState(null, '', `?card=${id}`)
  } catch (error) {
    showToast(error.message)
  }
}

const bringBack = async () => {
  await reload()
  outside.value = null
  showToast('Back on the board')
}

const closeTrello = () => {
  panel.value = null
  window.history.replaceState(null, '', window.location.pathname)
  reload()
}

const reload = async () => {
  try {
    board.value = await api('GET', `/boards/${board.value.id}.json`)
  } catch (error) {
    showToast(error.message)
  }
}

// The screen changes first; if the server refuses, the board goes back to what is really saved
const save = async (request) => {
  try {
    await request
  } catch (error) {
    await reload()
    showToast(error.message)
  }
}

const startAdding = (list) => {
  title.value = ''
  adding.value = list.id
}

const addCard = async (list) => {
  const text = title.value.trim()
  if (!text) return
  title.value = ''
  try {
    const card = await api('POST', `/lists/${list.id}/cards`, { card: { title: text } })
    list.cards.push(card)
    if (hidden.value.has(card.id)) clearFilter()
    await nextTick()
    const el = cardEl(card.id)
    el?.scrollIntoView({ block: 'nearest' })
    arrive(el)
  } catch (error) {
    title.value = text
    showToast(error.message)
  }
}

const moveCard = (card, listId, index) => {
  const from = board.value.lists.find((l) => l.cards.includes(card))
  from.cards.splice(from.cards.indexOf(card), 1)
  listById(listId).cards.splice(index, 0, card)
  return save(api('POST', `/cards/${card.id}/move`, { list_id: listId, position: index }).then((change) => followRepeat(card, from, change)))
}

// Finishing a repeating card adds the next one; un-finishing it takes that away again
const followRepeat = async (card, from, { card: saved, added, removed }) => {
  Object.assign(card, saved)
  if (removed) board.value.lists.forEach((l) => { l.cards = l.cards.filter((c) => c.id !== removed) })
  if (!added) return
  listById(from.id).cards.push(added)
  showToast(`Next one is due ${dueLabel(added.due_on)}`)
  await nextTick()
  const el = cardEl(added.id)
  if (el) arrive(el)
}

const arrange = (list, cards) => api('POST', `/lists/${list.id}/arrange`, { card_ids: cards.map((c) => c.id) })
// Undo puts the list back exactly as it was
const changeCards = async (list, text, request) => {
  const before = [...list.cards]
  await save(request().then(async () => {
    await reload()
    showToast(text, async () => {
      await save(arrange(list, before))
      reload()
    })
  }))
}
const moveCards = (list, to) => {
  const cards = shown(list)
  gathering.value = null
  return changeCards(list, `Moved ${count(cards)} to ${to.name}`, () => arrange(to, cards))
}
const archiveCards = (list) => {
  const cards = shown(list)
  return changeCards(list, `Archived ${count(cards)}`, () => api('POST', `/lists/${list.id}/archive_cards`, { card_ids: cards.map((c) => c.id) }))
}
const sort = (list, key) => {
  // Undated cards go last
  const cards = [...list.cards].sort((a, b) => (a[key] || '9999').localeCompare(b[key] || '9999', undefined, { numeric: true }))
  return changeCards(list, `Sorted ${list.name}`, () => arrange(list, cards))
}
const fold = (list, collapsed) => {
  slide(listsEl.value, '.list', () => { list.collapsed = collapsed })
  updateList(list, { collapsed })
}

const removeCard = (card) => {
  const root = document.documentElement
  root.classList.add('discarding')
  morph(() => {
    openId.value = null
    board.value.lists.forEach((l) => { l.cards = l.cards.filter((c) => c.id !== card.id) })
  }).then(() => root.classList.remove('discarding'))
  window.history.replaceState(null, '', window.location.pathname)
  showToast('Card archived', async () => {
    await save(api('POST', `/cards/${card.id}/restore`))
    reload()
  })
}

const addList = async () => {
  const name = listName.value.trim()
  if (!name) return
  try {
    board.value.lists.push(await api('POST', `/boards/${board.value.id}/lists`, { list: { name } }))
    listName.value = ''
  } catch (error) {
    showToast(error.message)
  }
}

const updateList = (list, changes) => save(api('PATCH', `/lists/${list.id}`, { list: changes }))

const recolor = (list, color) => {
  list.color = color
  updateList(list, { color })
}

const renameList = (list, value) => {
  if (renaming.value !== list.id) return // Escape already closed it
  renaming.value = null
  const name = value.trim()
  if (!name || name === list.name) return
  list.name = name
  updateList(list, { name })
}

const moveList = (from, to, animate = true) => {
  const list = board.value.lists[from]
  const change = () => {
    board.value.lists.splice(from, 1)
    board.value.lists.splice(to, 0, list)
  }
  if (animate) slide(listsEl.value, '.list', change)
  else change() // dragged there by hand
  updateList(list, { position: to })
}

const finishIn = (list) => {
  board.value.lists.forEach((l) => { l.done = l === list })
  updateList(list, { done: true })
}

const archiveList = async (list) => {
  slide(listsEl.value, '.list', () => { board.value.lists = board.value.lists.filter((l) => l !== list) })
  await save(api('POST', `/lists/${list.id}/archive`))
}

// Sortable moves the element itself. Put it back and change the data instead, so Vue stays in charge of the page.
const putBack = ({ item, from, oldIndex }) => {
  item.remove()
  from.insertBefore(item, from.children[oldIndex] || null)
}

const cardEl = (id) => listsEl.value.querySelector(`[data-card="${id}"]`)
const listEl = (id) => listsEl.value.querySelector(`.list[data-list="${id}"]`)

// Sortable decides where things go. What you see in your hand is ours (see carry), so its own copy is hidden.
let held = null
let lastPointer = null
const pointerEvents = ['pointerdown', 'pointermove', 'pointerup', 'pointercancel']
const notePointer = (event) => { lastPointer = event }
const pickUp = ({ item }) => { held = carry(item, lastPointer) }
const putDown = async (find) => {
  await nextTick()
  held?.drop(find())
  held = null
}

const dragging = {
  animation: still() ? 0 : 320,
  easing: getComputedStyle(document.documentElement).getPropertyValue('--spring').trim(),
  forceFallback: true,
  fallbackTolerance: 5,
  delay: 180,
  delayOnTouchOnly: true,
  ghostClass: 'drag-ghost',
  fallbackClass: 'drag-hidden',
  onStart: pickUp,
  onChange: ({ item }) => jiggleAround(item, 0.35) // those that just made room
}
const sortables = new Map()

const connectCards = () => {
  const current = new Set(listsEl.value.querySelectorAll('.cards'))
  sortables.forEach((sortable, el) => {
    if (current.has(el)) return
    sortable.destroy()
    sortables.delete(el)
  })
  current.forEach((el) => {
    if (sortables.has(el)) return
    sortables.set(el, Sortable.create(el, {
      ...dragging,
      group: 'cards',
      onEnd: (event) => {
        putBack(event)
        const { from, to, oldIndex, newIndex } = event
        const card = listById(Number(from.dataset.list)).cards[oldIndex]
        if (from !== to || oldIndex !== newIndex) moveCard(card, Number(to.dataset.list), newIndex)
        putDown(() => cardEl(card.id))
      }
    }))
  })
}

let listSortable
const followUrl = () => { openId.value = cardFromUrl() }

const invite = () => {
  openCard(null)
  panel.value = 'people'
}

// Other people's changes arrive as they make them. They wait while something here would be pulled out of your hands,
// or while a change of your own is still being saved, since the answer could be from before it.
const dialog = ref(null)
let stale = false
let asking = false
let retry
const busy = () => held || lastPointer?.buttons || renaming.value || gathering.value || panel.value === 'settings' || saving.value

const catchUp = async () => {
  clearTimeout(retry)
  if (!stale || asking || document.visibilityState !== 'visible') return
  if (busy()) {
    retry = setTimeout(catchUp, 300)
    return
  }
  stale = false
  asking = true
  const before = saves
  const id = openId.value
  try {
    const [fresh, card] = await Promise.all([
      api('GET', `/boards/${board.value.id}.json`),
      id && api('GET', `/cards/${id}`).catch((error) => { if (error.status !== 404) throw error })
    ])
    if (busy() || saves !== before || openId.value !== id) stale = true
    else show(fresh, id, card)
  } catch (error) {
    if (error.status === 404) window.location.href = '/boards' // deleted, or they are no longer on it
    // Anything else is a bad connection, and there is another try as soon as it is back
  } finally {
    asking = false
  }
  if (stale) retry = setTimeout(catchUp, 300)
}

const show = (fresh, id, card) => {
  if (id && !card) {
    openId.value = null
    window.history.replaceState(null, '', window.location.pathname)
    showToast('Someone deleted that card')
  }
  slide(listsEl.value, '.list, .card', () => {
    if (card?.archived) outside.value = card // it stays open, and says so
    board.value = fresh
    if (card) dialog.value?.catchUp(card)
  })
}

const markStale = () => {
  stale = true
  catchUp()
}
// Also on returning to the tab, for networks that don't let live updates through
const comeBack = () => { if (shared.value) markStale() }
let stopWatching

onMounted(() => {
  document.addEventListener('visibilitychange', comeBack)
  stopWatching = watchBoard(board.value.id, markStale)
  pointerEvents.forEach((name) => document.addEventListener(name, notePointer, { capture: true, passive: true }))
  connectCards()
  listSortable = Sortable.create(listsEl.value, {
    ...dragging,
    draggable: '.list',
    handle: '.list-head h2',
    onEnd: (event) => {
      putBack(event)
      const { id } = board.value.lists[event.oldIndex]
      if (event.oldIndex !== event.newIndex) moveList(event.oldIndex, event.newIndex, false)
      putDown(() => listEl(id))
    }
  })
  window.addEventListener('popstate', followUrl)
})
onUpdated(connectCards)
onUnmounted(() => {
  document.removeEventListener('visibilitychange', comeBack)
  stopWatching()
  clearTimeout(retry)
  pointerEvents.forEach((name) => document.removeEventListener(name, notePointer, { capture: true }))
  listSortable.destroy()
  sortables.forEach((sortable) => sortable.destroy())
  window.removeEventListener('popstate', followUrl)
})
</script>

<style>
/* The board fills the window, so it opts out of the reading-width page */
main.board-page { flex: 1; display: flex; max-width: none; min-height: 0; padding: 0; }
body:has(.board-page) { height: 100dvh; }
.drag-ghost { border-style: dashed !important; background: color-mix(in oklab, var(--ink) 5%, transparent) !important; }
.drag-ghost > * { visibility: hidden; }
.drag-hidden { visibility: hidden; }
body:has(.carried:not(.landing)) { cursor: grabbing; user-select: none; }
</style>

<style scoped>
.page { view-transition-class: board board-page; flex: 1; display: flex; flex-direction: column; min-width: 0; min-height: 0; background: color-mix(in oklab, var(--tint) 45%, var(--paper)); }
:global(html[data-theme="dark"] .board-page > .page) { background: oklch(from var(--tint) 34% calc(c * 0.75) h); }
/* A flavour the reader picked is the ground everywhere; the lists on it keep their own colours */
:global(html[data-flavour]:not([data-flavour="plain"]) .board-page > .page) { background: var(--field); }
header { display: flex; flex-wrap: wrap; align-items: center; gap: 8px; padding: 16px 24px 12px; }
h1 { flex: 1; font-size: 1.5rem; }
.filters { display: flex; flex-wrap: wrap; align-items: center; gap: 8px; padding: 0 24px 12px; }
.filters .input { flex: 0 1 200px; width: auto; min-width: 0; }
.gather { display: grid; gap: 16px; justify-items: start; }
.gather h2 { padding-right: 44px; }
.gather label { width: 100%; font-weight: 500; }
.gather .input { margin-top: 4px; font-weight: 400; }
.lists { flex: 1; display: flex; align-items: flex-start; gap: 12px; min-height: 0; padding: 4px 24px 24px; overflow-x: auto; }
.list, .new-list { flex: none; width: 288px; }
.list { display: flex; flex-direction: column; max-height: 100%; border: 1px solid color-mix(in oklab, var(--tint) 45%, var(--sunken)); border-radius: var(--radius); background: color-mix(in oklab, var(--tint) 16%, var(--sunken)); }
.list.folded { width: 48px; }
.unfold { display: flex; flex-direction: column; align-items: center; gap: 10px; min-height: 0; padding: 12px 0 16px; border: 0; border-radius: calc(var(--radius) - 1px); }
.unfold:hover { filter: brightness(1.06); }
.unfold strong { overflow: hidden; writing-mode: vertical-rl; font-family: var(--font-display); text-overflow: ellipsis; white-space: nowrap; }
.list-head { display: flex; align-items: center; gap: 8px; padding: 8px 8px 4px 14px; }
.list-head, .unfold { background: var(--tint); color: var(--on-tint); }
.list-head { border-radius: calc(var(--radius) - 1px) calc(var(--radius) - 1px) 0 0; }
.list-head > .muted, .unfold .muted, .list-head :deep(summary) { color: inherit; }
.list-head :deep(.items) { color: var(--ink); }
.list-head :deep(summary svg) { stroke-width: 3; }
.points { white-space: nowrap; }
.list-color { padding: 8px; }
.list-head h2 { flex: 1; font-size: 1rem; cursor: grab; }
.cards { display: flex; flex-direction: column; gap: 8px; min-height: 12px; padding: 8px 8px 4px; overflow: hidden auto; }
.card { position: relative; flex: none; padding: 10px 12px; border: 1px solid var(--rule); border-radius: var(--radius-control); background: var(--surface); }
:global(html[data-theme="dark"] .list[data-list]) { background: oklch(from var(--tint) 21% calc(c * 0.3) h); }
:global(html[data-theme="dark"] .card[data-card]) { border-color: transparent; background: oklch(from var(--tint) 31% calc(c * 0.38) h); }
.list-head :focus-visible, .unfold:focus-visible { outline-color: var(--on-tint); outline-offset: -3px; }
.cards { scrollbar-color: color-mix(in oklab, var(--tint) 60%, var(--sunken)) transparent; scrollbar-width: thin; }
.card:hover { border-color: var(--tint); }
.card a { font-weight: 500; text-decoration: none; overflow-wrap: anywhere; }
.card a::after { content: ''; position: absolute; inset: 0; border-radius: inherit; }
.card a:focus-visible { outline: none; }
.card:has(a:focus-visible) { outline: 2px solid var(--accent); outline-offset: 1px; }
.labels { display: flex; flex-wrap: wrap; gap: 4px; margin-bottom: 6px; }
.labels span { padding: 1px 8px; border-radius: 6px; background: var(--tint); color: var(--on-tint); font-size: 0.8125rem; font-weight: 500; }
.facts { display: flex; flex-wrap: wrap; gap: 4px 12px; margin-top: 6px; color: var(--muted); font-size: 0.875rem; }
.facts > span { display: inline-flex; align-items: center; gap: 3px; }
.facts .on-it { margin-left: auto; gap: 0; }
.facts svg { width: 15px; height: 15px; }
.add { justify-content: flex-start; margin: 4px 8px 8px; padding: 0 8px; color: var(--muted); }
.composer { display: flex; flex-wrap: wrap; gap: 8px; padding: 4px 8px 8px; }
.new-list { display: grid; gap: 8px; }
.new-list .input { min-height: 48px; border-color: transparent; background: color-mix(in oklab, var(--surface) 65%, transparent); }
@media (max-width: 640px) {
  header, .filters { padding-inline: 16px; }
  .filters .input { flex: 1 1 140px; }
  h1 { flex-basis: 100%; }
  .lists { padding-inline: 16px; scroll-snap-type: x proximity; scroll-padding: 16px; }
  .list:not(.folded), .new-list { width: min(288px, 84vw); scroll-snap-align: start; }
}
</style>
