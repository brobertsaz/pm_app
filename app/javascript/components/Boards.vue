<template>
  <header class="page-head"><h1>Boards</h1></header>
  <ul class="boards">
    <li v-for="board in boards" :key="board.id" :class="`tint-${board.color}`">
      <a :href="`/boards/${board.id}`" :style="{ viewTransitionName: `board-${board.id}` }">
        <h2>{{ board.name }}</h2>
        <span>{{ board.open }} open {{ board.open === 1 ? 'card' : 'cards' }}{{ board.people > 1 ? `, ${board.people} people` : '' }}</span>
      </a>
    </li>
    <li class="new panel">
      <h2>{{ boards.length ? 'New board' : 'Make your first board' }}</h2>
      <NewBoard />
    </li>
  </ul>
  <Toast />
</template>

<script setup>
import NewBoard from './NewBoard.vue'
import Toast from './Toast.vue'

defineProps({ boards: { type: Array, required: true } })
</script>

<style scoped>
.boards { display: grid; grid-template-columns: repeat(auto-fill, minmax(min(100%, 280px), 1fr)); gap: 16px; align-items: start; }
.boards a { display: flex; flex-direction: column; justify-content: space-between; min-height: 132px; padding: 16px; border-radius: var(--radius); background: var(--tint); color: var(--on-tint); text-decoration: none; view-transition-class: board board-tile; transition: translate 250ms var(--spring); }
.boards a:hover { translate: 0 -3px; }
.boards a:active { translate: 0; }
.boards a:hover h2 { text-decoration: underline; text-decoration-thickness: 2px; }
.new { display: grid; gap: 12px; padding: 16px; }
</style>
