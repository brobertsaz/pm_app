<template>
  <div class="page" :class="`tint-${board.color}`" :style="{ viewTransitionName: `board-${board.id}` }">
    <header>
      <h1>{{ board.name }}</h1>
      <button class="btn" @click="panel = 'settings'">Board settings</button>
      <button class="btn" @click="panel = 'archive'">Archive</button>
    </header>

    <div ref="listsEl" class="lists">
      <section v-for="(list, index) in board.lists" :key="list.id" class="list" :data-list="list.id">
        <div class="list-head">
          <input v-if="renaming === list.id" class="input" :value="list.name" maxlength="80" aria-label="List name" @vue:mounted="({ el }) => el.select()" @keydown.enter="$event.target.blur()" @keydown.esc="renaming = null" @blur="renameList(list, $event.target.value)">
          <h2 v-else title="Drag to reorder" @click="renaming = list.id">{{ list.name }}</h2>
          <span class="muted" :aria-label="`${list.cards.length} cards`">{{ list.cards.length }}</span>
          <Menu :label="`${list.name} list options`">
            <button @click="renaming = list.id">Rename</button>
            <button :disabled="index === 0" @click="moveList(index, index - 1)">Move left</button>
            <button :disabled="index === board.lists.length - 1" @click="moveList(index, index + 1)">Move right</button>
            <button :disabled="list.done" @click="finishIn(list)">{{ list.done ? 'Finished cards go here' : 'Use for finished cards' }}</button>
            <button :disabled="list.done" @click="archiveList(list)">Archive list</button>
          </Menu>
        </div>

        <ul class="cards" :data-list="list.id">
          <li v-for="card in list.cards" :key="card.id" class="card" :data-card="card.id" :style="{ viewTransitionName: morphing === card.id && openId !== card.id ? 'card' : null }" @pointerenter="prepare(card.id)">
            <div v-if="card.label_ids.length" class="labels">
              <span v-for="label in labelsOf(card)" :key="label.id" :class="`tint-${label.color}`">{{ label.name }}</span>
            </div>
            <a :href="`?card=${card.id}`" draggable="false" @click.prevent="openCard(card.id)">{{ card.title }}</a>
            <p v-if="card.due_on || card.described || card.checklist || card.comments || card.files" class="facts">
              <span v-if="card.due_on" :class="{ 'is-late': !list.done && daysUntil(card.due_on) < 0 }">{{ dueLabel(card.due_on, list.done) }}</span>
              <span v-if="card.described" title="Has a description"><Icon name="text" /><span class="visually-hidden">Has a description</span></span>
              <span v-if="card.checklist" title="Checklist"><Icon name="check" />{{ card.checked }}/{{ card.checklist }}</span>
              <span v-if="card.comments" title="Comments"><Icon name="comment" />{{ card.comments }}</span>
              <span v-if="card.files" title="Files"><Icon name="file" />{{ card.files }}</span>
            </p>
          </li>
        </ul>

        <form v-if="adding === list.id" class="composer" @submit.prevent="addCard(list)">
          <textarea v-model="title" class="input" rows="2" maxlength="500" placeholder="What needs doing?" aria-label="Card title" @vue:mounted="({ el }) => el.focus()" @keydown.enter.exact.prevent="addCard(list)" @keydown.esc="adding = null"></textarea>
          <button class="btn primary">Add card</button>
          <button type="button" class="btn quiet" @click="adding = null">Close</button>
        </form>
        <button v-else class="btn quiet add" @click="startAdding(list)"><Icon name="plus" />Add a card</button>
      </section>

      <form class="new-list" @submit.prevent="addList">
        <input v-model="listName" class="input" placeholder="Add a list" aria-label="New list name" maxlength="80" autocomplete="off">
        <button v-if="listName.trim()" class="btn primary">Add list</button>
      </form>
    </div>

    <CardDialog v-if="opened" :key="opened.card.id" :card="opened.card" :list="opened.list" :board="board" :ready="details" @move="moveCard" @archived="removeCard" @close="openCard(null)" />
    <BoardSettings v-if="panel === 'settings'" :board="board" @close="panel = null" />
    <ArchiveDialog v-if="panel === 'archive'" :board-id="board.id" @restored="reload" @close="panel = null" />
    <Toast />
  </div>
</template>

<script setup>
import { computed, nextTick, onMounted, onUnmounted, onUpdated, ref, shallowRef } from 'vue'
import Sortable from 'sortablejs'
import api from '../lib/api'
import { daysUntil, dueLabel } from '../lib/dates'
import { arrive, carry, morph, slide, still } from '../lib/motion'
import { showToast } from '../lib/toast'
import ArchiveDialog from './ArchiveDialog.vue'
import BoardSettings from './BoardSettings.vue'
import CardDialog from './CardDialog.vue'
import Icon from './Icon.vue'
import Menu from './Menu.vue'
import Toast from './Toast.vue'

const props = defineProps({ board: { type: Object, required: true }, linked: { type: Object, default: null } })

const board = ref(props.board)
const listsEl = ref(null)
const adding = ref(null)
const title = ref('')
const listName = ref('')
const renaming = ref(null)
const panel = ref(null)

const cardFromUrl = () => Number(new URLSearchParams(window.location.search).get('card')) || null
const openId = ref(cardFromUrl())

const opened = computed(() => {
  for (const list of board.value.lists) {
    const card = list.cards.find((c) => c.id === openId.value)
    if (card) return { card, list }
  }
  return null
})

const labelsOf = (card) => board.value.labels.filter((l) => card.label_ids.includes(l.id))
const listById = (id) => board.value.lists.find((l) => l.id === id)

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
  return save(api('POST', `/cards/${card.id}/move`, { list_id: listId, position: index }))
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
  onStart: pickUp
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

onMounted(() => {
  document.addEventListener('pointerdown', notePointer, { capture: true, passive: true })
  document.addEventListener('pointermove', notePointer, { capture: true, passive: true })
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
  document.removeEventListener('pointerdown', notePointer, { capture: true })
  document.removeEventListener('pointermove', notePointer, { capture: true })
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
:global(html[data-theme="dark"] .board-page > .page) { background: color-mix(in oklab, var(--tint) 14%, var(--paper)); }
header { display: flex; flex-wrap: wrap; align-items: center; gap: 8px; padding: 16px 24px 12px; }
h1 { flex: 1; font-size: 1.5rem; }
.lists { flex: 1; display: flex; align-items: flex-start; gap: 12px; min-height: 0; padding: 4px 24px 24px; overflow-x: auto; }
.list, .new-list { flex: none; width: 288px; }
.list { display: flex; flex-direction: column; max-height: 100%; border: 1px solid var(--rule); border-radius: var(--radius); background: var(--sunken); }
.list-head { display: flex; align-items: center; gap: 8px; padding: 8px 8px 4px 14px; }
.list-head h2 { flex: 1; font-size: 1rem; cursor: grab; }
.cards { display: flex; flex-direction: column; gap: 8px; min-height: 12px; padding: 4px 8px; overflow-y: auto; }
.card { position: relative; flex: none; padding: 10px 12px; border: 1px solid var(--rule); border-radius: var(--radius-control); background: var(--surface); }
.card:hover { border-color: var(--muted); }
.card a { font-weight: 500; text-decoration: none; overflow-wrap: anywhere; }
.card a::after { content: ''; position: absolute; inset: 0; border-radius: inherit; }
.card a:focus-visible { outline: none; }
.card:has(a:focus-visible) { outline: 2px solid var(--accent); outline-offset: 1px; }
.labels { display: flex; flex-wrap: wrap; gap: 4px; margin-bottom: 6px; }
.labels span { padding: 1px 8px; border-radius: 6px; background: var(--tint); color: var(--on-tint); font-size: 0.8125rem; font-weight: 500; }
.facts { display: flex; flex-wrap: wrap; gap: 2px 12px; margin-top: 6px; color: var(--muted); font-size: 0.875rem; }
.facts > span { display: inline-flex; align-items: center; gap: 3px; }
.facts svg { width: 15px; height: 15px; }
.facts .is-late { color: var(--error); }
.add { justify-content: flex-start; margin: 4px 8px 8px; padding: 0 8px; color: var(--muted); }
.composer { display: flex; flex-wrap: wrap; gap: 8px; padding: 4px 8px 8px; }
.new-list { display: grid; gap: 8px; }
.new-list .input { min-height: 48px; border-color: transparent; background: color-mix(in oklab, var(--surface) 65%, transparent); }
@media (max-width: 640px) {
  header { padding-inline: 16px; }
  h1 { flex-basis: 100%; }
  .lists { padding-inline: 16px; scroll-snap-type: x proximity; scroll-padding: 16px; }
  .list, .new-list { width: min(288px, 84vw); scroll-snap-align: start; }
}
</style>
