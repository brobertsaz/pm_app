import { createApp } from 'vue'
import Board from './components/Board.vue'
import Boards from './components/Boards.vue'
import Calendar from './components/Calendar.vue'
import Today from './components/Today.vue'
import { setUpThemeMenu } from './lib/theme'
import { welcome } from './lib/welcome'

const components = { Board, Boards, Calendar, Today }

document.querySelectorAll('[data-vue]').forEach((el) => {
  createApp(components[el.dataset.vue], JSON.parse(el.dataset.props)).mount(el)
})

const welcomeBoard = document.querySelector('.welcome-board')
if (welcomeBoard) welcome(welcomeBoard)

const themeMenu = document.querySelector('#theme-menu')
if (themeMenu) setUpThemeMenu(themeMenu)
