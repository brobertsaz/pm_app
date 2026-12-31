<template>
  <Modal label="Progress" @close="$emit('close')">
    <h2>Progress</h2>
    <p v-if="error" class="is-late" role="alert">{{ error }}</p>
    <p v-else-if="!progress" class="muted">Loading</p>
    <div v-else class="body">
      <div class="answer">
        <p class="headline">{{ headline }}</p>
        <p v-if="grown">{{ grown }}</p>
        <p v-if="progress.total" class="muted">{{ amount(progress.left) }} left<template v-if="progress.finish_on">, finishing about {{ progress.pace_per_week }} a week</template>.{{ unestimated }}</p>
      </div>

      <label class="target">Target date
        <input class="input" type="date" :value="progress.target_on" @change="setTarget($event.target.value || null)">
      </label>

      <figure v-if="progress.total && days.length > 1">
        <figcaption>
          <strong>{{ formatDay(at[0]) }}</strong>
          <span><i class="key total"></i>{{ at[1] }} in total</span>
          <span><i class="key finished"></i>{{ at[2] }} finished</span>
        </figcaption>
        <div class="chart">
          <span v-for="tick in ticks" :key="tick" class="tick" :style="{ top: `${200 - tick / top * 200}px` }">{{ tick }}</span>
          <div class="plot">
            <svg viewBox="0 0 100 100" preserveAspectRatio="none" aria-hidden="true">
              <line v-for="tick in ticks" :key="tick" class="grid" x1="0" x2="100" :y1="y(tick)" :y2="y(tick)" />
              <line v-if="targetX !== null" class="goal" :x1="targetX" :x2="targetX" y1="0" y2="100" />
              <line v-if="picked !== null" class="cross" :x1="x(at[0])" :x2="x(at[0])" y1="0" y2="100" />
              <template v-if="progress.finish_on">
                <line class="total ahead" :x1="todayX" :x2="x(progress.finish_on)" :y1="y(progress.total)" :y2="y(progress.total)" />
                <line class="finished ahead" :x1="todayX" :x2="x(progress.finish_on)" :y1="y(progress.finished)" :y2="y(progress.total)" />
              </template>
              <polyline class="total" :points="line(1)" />
              <polyline class="finished" :points="line(2)" />
              <line v-for="n in [1, 2]" :key="n" class="dot" :class="n === 1 ? 'total' : 'finished'" :x1="x(at[0])" :x2="x(at[0])" :y1="y(at[n])" :y2="y(at[n])" />
            </svg>
            <span v-if="targetX !== null" class="goal-name" :class="{ left: targetX > 50 }" :style="{ left: `${targetX}%` }">Target</span>
            <input type="range" min="0" :max="days.length - 1" :value="picked ?? days.length - 1" :style="{ width: `${todayX}%` }" aria-label="Day on the chart" :aria-valuetext="`${formatDay(at[0])}: ${at[1]} in total, ${at[2]} finished`" @input="picked = Number($event.target.value)" @pointermove="follow" @pointerleave="picked = null" @blur="picked = null">
          </div>
          <div class="dates muted"><span>{{ formatDay(days[0][0]) }}</span><span>{{ formatDay(lastDay) }}</span></div>
        </div>
        <details>
          <summary>Show as a table</summary>
          <table>
            <thead><tr><th scope="col">Day</th><th scope="col">Total</th><th scope="col">Finished</th></tr></thead>
            <tbody><tr v-for="day in weekly" :key="day[0]"><th scope="row">{{ formatDay(day[0]) }}</th><td>{{ day[1] }}</td><td>{{ day[2] }}</td></tr></tbody>
          </table>
        </details>
      </figure>

      <section v-if="progress.growth?.cards.length">
        <h3>Added since {{ formatDay(progress.target_set_on) }}</h3>
        <ul class="rows">
          <li v-for="card in progress.growth.cards" :key="card.id">
            <a :href="`?card=${card.id}`" @click.prevent="$emit('open', card.id)">{{ card.title }}</a>
            <span class="muted">{{ size(card) }}{{ formatDay(card.on) }}</span>
          </li>
        </ul>
      </section>
    </div>
  </Modal>
</template>

<script setup>
import { computed, ref, watch } from 'vue'
import api from '../lib/api'
import { daysBetween, formatDay, parseDay, toDay } from '../lib/dates'
import { showToast } from '../lib/toast'
import Modal from './Modal.vue'

const props = defineProps({ board: { type: Object, required: true } })
defineEmits(['open', 'close'])

const url = `/boards/${props.board.id}`
const progress = ref(null)
const error = ref('')
const picked = ref(null) // which day is being pointed at; otherwise the latest

const load = async () => {
  try {
    progress.value = await api('GET', `${url}/progress`)
    error.value = ''
    picked.value = null
  } catch (e) { error.value = e.message }
}
watch(() => props.board, load, { immediate: true }) // the page puts a new board here when someone else changes it

const setTarget = async (target_on) => {
  try {
    await api('PATCH', url, { board: { target_on } })
  } catch (e) { showToast(e.message) }
  await load()
}

const unit = (n) => `${progress.value.uses_points ? 'point' : 'card'}${n === 1 ? '' : 's'}`
const amount = (n) => `${n} ${unit(n)}`
const span = (n) => {
  if (n === 7) return 'a week'
  if (n < 14) return `${n} ${n === 1 ? 'day' : 'days'}`
  return `${Math.round(n / 7)} weeks`
}
const later = (day, by) => {
  const date = parseDay(day)
  date.setDate(date.getDate() + by)
  return toDay(date)
}

const headline = computed(() => {
  const { total, left, target_on: target, finish_on: finish, estimate_from: from } = progress.value
  if (!total) return 'No cards to count yet.'
  if (!left) return 'Everything here is finished.'
  if (from) return `There will be an estimate from ${formatDay(from)}, after two weeks of history.`
  if (!finish) return 'Nothing was finished in the last four weeks, so there is no pace to estimate from.'
  if (!target) return `Done around ${formatDay(finish)}`
  const late = daysBetween(target, finish)
  if (!late) return `Done around ${formatDay(finish)}, right on your target`
  return `Done around ${formatDay(finish)}, ${span(Math.abs(late))} ${late > 0 ? 'after' : 'before'} your ${formatDay(target)} target`
})

const grown = computed(() => {
  const { growth, finish_on: finish, target_set_on: since } = progress.value
  if (!growth?.added && !growth?.dropped) return ''
  const { added, dropped, days } = growth
  const what = [added && `${amount(added)} added`, dropped && `${amount(dropped)} dropped`].filter(Boolean).join(' and ')
  const start = `${what} since the target was set on ${formatDay(since)}.`
  if (!days || !finish) return start
  if (days < 0) return `${start} That brings the finish about ${span(-days)} closer.`
  const without = later(finish, -days)
  return `${start} That pushes the finish back about ${span(days)}${daysBetween(toDay(new Date()), without) > 0 ? `: without it, around ${formatDay(without)}` : ''}.`
})

const unestimated = computed(() => {
  const n = progress.value.without_points
  if (!n) return ''
  return n === 1 ? ' 1 card has no points yet and counts as average.' : ` ${n} cards have no points yet and count as average.`
})

const size = ({ points, was }) => {
  if (!progress.value.uses_points) return ''
  if (was !== null) return `${was} to ${amount(points ?? 0)}, `
  return points === null ? 'No points, ' : `${amount(points)}, `
}

// The chart is drawn on a 100 by 100 square and stretched to fit
const days = computed(() => progress.value.days)
const at = computed(() => days.value[picked.value ?? days.value.length - 1])
const today = computed(() => days.value.at(-1)[0])
const lastDay = computed(() => {
  // A date far ahead would squeeze what has happened so far into nothing
  const furthest = later(today.value, Math.max(30, days.value.length * 3))
  const wanted = [today.value, progress.value.finish_on, progress.value.target_on].filter(Boolean).sort().at(-1)
  return wanted < furthest ? wanted : furthest
})
const x = (day) => daysBetween(days.value[0][0], day) / daysBetween(days.value[0][0], lastDay.value) * 100
const todayX = computed(() => x(today.value))
const targetX = computed(() => {
  const place = progress.value.target_on ? x(progress.value.target_on) : -1
  return place >= 0 && place <= 100 ? place : null
})

const step = computed(() => {
  const most = Math.max(...days.value.map((day) => day[1]), 1)
  const size = 10 ** Math.floor(Math.log10(most / 2))
  return Math.max(1, [1, 2, 5, 10].map((n) => n * size).find((n) => n * 3 >= most))
})
const top = computed(() => Math.ceil(Math.max(...days.value.map((day) => day[1]), 1) / step.value) * step.value)
const ticks = computed(() => Array.from({ length: top.value / step.value + 1 }, (_, n) => n * step.value))
const y = (n) => 100 - n / top.value * 100
const line = (n) => days.value.map((day) => `${x(day[0])},${y(day[n])}`).join(' ')

const follow = ({ clientX, currentTarget }) => {
  const box = currentTarget.getBoundingClientRect()
  const last = days.value.length - 1
  picked.value = Math.min(last, Math.max(0, Math.round((clientX - box.left) / box.width * last)))
}
const weekly = computed(() => [...days.value].reverse().filter((_, n) => n % 7 === 0))
</script>

<style scoped>
h2 { margin-bottom: 12px; }
.body { display: grid; gap: 24px; }
.answer { display: grid; gap: 8px; }
.headline { font: 700 1.25rem/1.3 var(--font-display); letter-spacing: -0.01em; text-wrap: balance; }
.target { justify-self: start; font-weight: 500; }
.target .input { display: block; width: 180px; margin-top: 4px; font-weight: 400; }
figure { min-width: 0; margin: 0; }
figcaption { display: flex; flex-wrap: wrap; gap: 4px 16px; margin-bottom: 28px; font-variant-numeric: tabular-nums; }
figcaption span { display: inline-flex; align-items: center; gap: 6px; }
.key { width: 16px; height: 3px; border-radius: 2px; background: var(--muted); }
.key.finished { background: var(--accent); }
.chart { position: relative; padding: 0 6px 24px 36px; }
.plot { position: relative; height: 200px; border-radius: 4px; }
.plot:has(:focus-visible) { outline: 2px solid var(--accent); outline-offset: 4px; }
.tick { position: absolute; left: 0; width: 28px; color: var(--muted); font-size: 0.8125rem; line-height: 1; translate: 0 -50%; text-align: right; font-variant-numeric: tabular-nums; }
svg { display: block; width: 100%; height: 100%; overflow: hidden; }
svg * { fill: none; stroke-width: 2; stroke-linecap: round; stroke-linejoin: round; vector-effect: non-scaling-stroke; }
svg .grid { stroke: var(--rule); stroke-width: 1; }
svg .cross { stroke: var(--muted); stroke-width: 1; }
svg .goal { stroke: var(--ink); stroke-width: 1.5; stroke-dasharray: 6 4; stroke-linecap: butt; }
svg .total { stroke: var(--muted); }
svg .finished { stroke: var(--accent); }
svg .ahead { stroke-dasharray: 2 5; }
svg .dot { stroke-width: 9; }
.goal-name { position: absolute; bottom: 100%; padding-bottom: 4px; font-size: 0.8125rem; line-height: 1; font-weight: 500; }
.goal-name.left { translate: -100% 0; }
.plot input { position: absolute; inset: 0 auto 0 0; height: 100%; margin: 0; opacity: 0; cursor: crosshair; touch-action: pan-y; }
.dates { position: absolute; right: 6px; bottom: 0; left: 36px; display: flex; justify-content: space-between; font-size: 0.8125rem; }
details { margin-top: 12px; }
summary { width: fit-content; cursor: pointer; }
table { width: 100%; margin-top: 8px; border-collapse: collapse; font-variant-numeric: tabular-nums; }
th, td { padding: 6px 0; border-bottom: 1px solid var(--rule); text-align: right; font-weight: 400; }
thead th { color: var(--muted); }
th:first-child { text-align: left; }
h3 { margin-bottom: 4px; }
li { display: flex; flex-wrap: wrap; align-items: baseline; gap: 4px 12px; padding: 8px 0; }
li a { flex: 1 1 200px; overflow-wrap: anywhere; }
</style>
