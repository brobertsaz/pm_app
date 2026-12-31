<template>
  <header class="page-head">
    <h1>Today</h1>
    <p>{{ dateLine }}</p>
  </header>

  <section v-if="!boards.length" class="panel first">
    <h2>Make your first board</h2>
    <p class="muted">A board holds one project. Its cards move from To do to Done, and any card with a due date shows up here on the day.</p>
    <NewBoard />
  </section>

  <div v-else ref="page" class="layout">
    <div>
      <form v-if="openBoards.length" class="add" @submit.prevent="add">
        <input v-model="draft.title" class="input" placeholder="Add something to do" aria-label="Card title" maxlength="500" autocomplete="off">
        <select v-model="draft.board" class="input" aria-label="Board">
          <option v-for="board in openBoards" :key="board.id" :value="board">{{ board.name }}</option>
        </select>
        <input v-model="draft.due_on" class="input" type="date" aria-label="Due date" required>
        <button class="btn primary" :disabled="!draft.title.trim() || busy">Add</button>
      </form>

      <fieldset v-if="boards.some((b) => b.shared)" class="whose">
        <legend class="visually-hidden">Whose cards</legend>
        <label v-for="choice in ['Everyone', 'Just mine']" :key="choice"><input v-model="whose" type="radio" name="whose" class="visually-hidden" :value="choice">{{ choice }}</label>
      </fieldset>

      <section v-if="!groups.length && cards.length" class="panel empty">
        <h2>Nothing due for you</h2>
        <p>Other people on your boards have cards due.</p>
      </section>
      <section v-else-if="!groups.length" class="panel empty">
        <h2>Nothing due</h2>
        <p>Give a card a due date and it shows up here, whichever board it is on.</p>
      </section>

      <section v-for="group in groups" :key="group.name" class="group" data-slide>
        <h2>{{ group.name }}</h2>
        <ul class="panel rows">
          <li v-for="card in group.cards" :key="card.key" class="due-card" data-slide :data-card="card.key">
            <label class="tick">
              <input type="checkbox" :checked="false" @change="finish(card)">
              <span class="visually-hidden">Mark “{{ card.title }}” done</span>
            </label>
            <a :href="`/boards/${card.board_id}?card=${card.card_id}`" @click="$event.currentTarget.closest('li').style.viewTransitionName = 'card'">
              <strong>{{ card.title }}</strong>
              <span class="where"><b :class="`tint-${boardOf(card).color}`">{{ boardOf(card).name }}</b> {{ card.card ? `step in ${card.card}` : `in ${card.list}` }}{{ card.waiting ? `, waiting on ${card.waiting}` : '' }}</span>
            </a>
            <Icon v-if="card.repeats" name="repeat" class="muted" aria-label="Repeats" />
            <span class="due due-chip" :class="dueTone(card.due_on) || 'muted'">{{ dueLabel(card.due_on) }}</span>
          </li>
        </ul>
      </section>
    </div>

    <aside>
      <h2>Boards</h2>
      <ul>
        <li v-for="board in boards" :key="board.id"><a :class="`tint-${board.color}`" :href="`/boards/${board.id}`" :style="{ viewTransitionName: `board-${board.id}` }">{{ board.name }}</a></li>
      </ul>
      <a href="/boards">New board</a>
    </aside>
  </div>
  <Toast />
</template>

<script setup>
import { computed, reactive, ref, watch } from 'vue'
import api from '../lib/api'
import { daysUntil, dueLabel, dueTone, toDay } from '../lib/dates'
import { fall, slide } from '../lib/motion'
import { showToast } from '../lib/toast'
import Icon from './Icon.vue'
import NewBoard from './NewBoard.vue'
import Toast from './Toast.vue'

const props = defineProps({ me: { type: Number, required: true }, cards: { type: Array, required: true }, steps: { type: Array, required: true }, boards: { type: Array, required: true } })

// Checklist steps with their own due date are listed like cards
const asCard = (card) => ({ ...card, key: `card-${card.id}`, card_id: card.id })
const cards = ref([...props.cards.map(asCard), ...props.steps.map((step) => ({ ...step, key: `step-${step.id}` }))])
const page = ref(null)
const rearrange = (change) => slide(page.value, '[data-slide]', change)
const busy = ref(false)
const openBoards = props.boards.filter((b) => b.first_list)
const draft = reactive({ title: '', board: openBoards[0], due_on: toDay(new Date()) })
const dateLine = new Date().toLocaleDateString('en-US', { weekday: 'long', month: 'long', day: 'numeric' })

const boardOf = (card) => props.boards.find((b) => b.id === card.board_id)

const groupOf = (card) => {
  const days = daysUntil(card.due_on)
  if (days < 0) return 'Overdue'
  if (days === 0) return 'Due today'
  return days <= 7 ? 'Next 7 days' : 'Later'
}

// Everyone's to start with, so a card nobody has taken isn't missed
const whose = ref(localStorage.getItem('whose') || 'Everyone')
watch(whose, (choice) => localStorage.setItem('whose', choice))
const justMine = computed(() => whose.value === 'Just mine' && props.boards.some((b) => b.shared))

const groups = computed(() => {
  const sorted = cards.value.filter((c) => c.mine || !justMine.value).sort((a, b) => a.due_on.localeCompare(b.due_on))
  return ['Overdue', 'Due today', 'Next 7 days', 'Later']
    .map((name) => ({ name, cards: sorted.filter((c) => groupOf(c) === name) }))
    .filter((group) => group.cards.length)
})

const add = async () => {
  const { board, due_on } = draft
  busy.value = true
  try {
    const mine = justMine.value || !board.shared
    // Added to your own list, so it is yours
    const person_ids = justMine.value && board.shared ? [props.me] : []
    const card = await api('POST', `/lists/${board.first_list.id}/cards`, { card: { title: draft.title.trim(), due_on, person_ids } })
    rearrange(() => cards.value.push(asCard({ ...card, mine, board_id: board.id, list: board.first_list.name })))
    draft.title = ''
  } catch (error) {
    showToast(error.message)
  } finally {
    busy.value = false
  }
}

const move = (card, list_id, position) => api('POST', `/cards/${card.id}/move`, { list_id, position })

const finish = async (card) => {
  fall(page.value.querySelector(`[data-card="${card.key}"]`))
  // A finished card takes its steps with it
  const gone = cards.value.filter((c) => c === card || (!card.card && c.card_id === card.id))
  rearrange(() => { cards.value = cards.value.filter((c) => !gone.includes(c)) })
  const restore = (removed) => rearrange(() => { cards.value = [...cards.value.filter((c) => c.card_id !== removed), ...gone] })
  const check = (done) => api('PATCH', `/checklist_items/${card.id}`, { checklist_item: { done } })
  try {
    const added = card.card ? await check(true) : (await move(card, boardOf(card).done_list_id, 0)).added
    if (added) rearrange(() => cards.value.push(asCard({ ...added, mine: card.mine, board_id: card.board_id, list: card.list })))
    showToast(added ? `Done. Next one is due ${dueLabel(added.due_on)}` : `Done: ${card.title}`, async () => {
      try {
        const change = card.card ? await check(false) : await move(card, card.list_id, card.position)
        restore(change?.removed)
      } catch (error) {
        showToast(error.message)
      }
    })
  } catch (error) {
    restore()
    showToast(error.message)
  }
}
</script>

<style scoped>
.first { display: grid; gap: 12px; max-width: 600px; padding: 24px; }
.layout { display: grid; grid-template-columns: minmax(0, 1fr) 240px; gap: 48px; align-items: start; }
.add { display: grid; grid-template-columns: minmax(0, 1fr) minmax(0, 170px) 150px auto; gap: 8px; margin-bottom: 32px; }
.whose { display: inline-flex; gap: 4px; margin: -8px 0 24px; padding: 4px; border: 0; border-radius: var(--radius-control); background: var(--sunken); }
.whose label { display: grid; place-items: center; min-height: 36px; padding: 0 14px; border-radius: 8px; font-weight: 500; cursor: pointer; }
.whose label:has(:checked) { background: var(--surface); box-shadow: inset 0 0 0 1px var(--rule); }
.whose label:has(:focus-visible) { outline: 2px solid var(--accent); outline-offset: 2px; }
.group { margin-bottom: 32px; }
.group h2 { margin-bottom: 10px; }
.due-card { background: var(--surface); display: flex; align-items: center; padding: 8px 16px 8px 6px; }
.due-card:first-child { border-radius: var(--radius) var(--radius) 0 0; }
.due-card:last-child { border-radius: 0 0 var(--radius) var(--radius); }
.due-card:only-child, .due-card.carried { border: 0; border-radius: var(--radius); }
.tick { display: grid; place-items: center; flex: none; width: 44px; height: 44px; cursor: pointer; }
.due-card a { flex: 1; min-width: 0; text-decoration: none; }
.due-card a:hover strong { text-decoration: underline; }
strong { display: block; font-weight: 500; overflow-wrap: anywhere; }
.where { display: flex; flex-wrap: wrap; align-items: center; gap: 2px 6px; margin-top: 3px; color: var(--muted); font-size: 0.875rem; }
.where b { padding: 0 7px; border-radius: 6px; background: var(--tint); color: var(--on-tint); font-size: 0.8125rem; font-weight: 500; }
.due { flex: none; margin-left: 12px; font-size: 0.9375rem; }
aside h2 { margin-bottom: 10px; }
aside ul { display: grid; gap: 8px; margin-bottom: 16px; }
aside li a { display: block; padding: 10px 14px; border-radius: var(--radius-control); background: var(--tint); color: var(--on-tint); font-weight: 500; text-decoration: none; overflow-wrap: anywhere; view-transition-class: board board-tile; }
aside li a:hover { text-decoration: underline; }
@media (max-width: 860px) { .layout { grid-template-columns: minmax(0, 1fr); gap: 16px; } }
@media (max-width: 640px) { .add { grid-template-columns: minmax(0, 1fr) minmax(0, 1fr); } .add .input:first-child, .add .btn { grid-column: 1 / -1; } }
</style>
