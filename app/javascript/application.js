import { createApp } from 'vue'
import Board from './components/Board.vue'
import Boards from './components/Boards.vue'
import Calendar from './components/Calendar.vue'
import Today from './components/Today.vue'

const components = { Board, Boards, Calendar, Today }

document.querySelectorAll('[data-vue]').forEach((el) => {
  createApp(components[el.dataset.vue], JSON.parse(el.dataset.props)).mount(el)
})

document.querySelector('[data-theme-toggle]')?.addEventListener('click', () => {
  const root = document.documentElement
  root.dataset.theme = root.dataset.theme === 'dark' ? 'light' : 'dark'
  localStorage.setItem('theme', root.dataset.theme)
})
