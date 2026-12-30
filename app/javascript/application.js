import { createApp, h } from 'vue'
import { createVuetify } from 'vuetify'
import * as components from 'vuetify/components'
import * as directives from 'vuetify/directives'
import '@mdi/font/css/materialdesignicons.css'
import 'vuetify/styles'

import { initialDarkMode } from './composables/useDarkMode'
import AdvancedSearch from './components/AdvancedSearch.vue'
import Analytics from './components/Analytics.vue'
import Calendar from './components/Calendar.vue'
import CommentThread from './components/CommentThread.vue'
import Dashboard from './components/Dashboard.vue'
import ExportMenu from './components/ExportMenu.vue'
import FileUploader from './components/FileUploader.vue'
import KanbanBoard from './components/KanbanBoard.vue'
import ProjectForm from './components/ProjectForm.vue'
import ProjectList from './components/ProjectList.vue'
import ProjectTemplates from './components/ProjectTemplates.vue'
import ThemeToggle from './components/ThemeToggle.vue'

const registry = {
  AdvancedSearch, Analytics, Calendar, CommentThread, Dashboard, ExportMenu,
  FileUploader, KanbanBoard, ProjectForm, ProjectList, ProjectTemplates, ThemeToggle
}

const theme = initialDarkMode() ? 'dark' : 'light'
document.documentElement.dataset.theme = theme

// Mirrors app/assets/stylesheets/_tokens.scss; Vuetify needs parseable colours, not CSS variables
const themes = {
  light: {
    dark: false,
    colors: {
      background: '#faf7ef', surface: '#fffdf9', 'on-surface': '#0c1c16', 'on-background': '#0c1c16',
      primary: '#007948', 'on-primary': '#fbfffc', secondary: '#52655c', error: '#be2323', warning: '#935a11',
      success: '#007948', info: '#52655c'
    }
  },
  dark: {
    dark: true,
    colors: {
      background: '#0b110e', surface: '#121a17', 'on-surface': '#e5ede9', 'on-background': '#e5ede9',
      primary: '#64c897', 'on-primary': '#05160d', secondary: '#9db0a6', error: '#f2897e', warning: '#e4b572',
      success: '#64c897', info: '#9db0a6'
    }
  }
}

const field = { variant: 'outlined', density: 'comfortable', color: 'primary', rounded: 'lg' }
const vuetify = createVuetify({
  components,
  directives,
  theme: { defaultTheme: theme, themes },
  defaults: {
    VBtn: { variant: 'flat', rounded: 'lg', class: 'text-none' },
    VCard: { flat: true, border: true, rounded: 'xl' },
    VTextField: field,
    VTextarea: field,
    VSelect: field,
    VAutocomplete: field
  }
})

// Mounts <div data-vue="Name" data-props='{...}'>; the shared Vuetify instance keeps themes in sync
const mounts = [...document.querySelectorAll('[data-vue]')]

mounts.forEach((el) => {
  const component = registry[el.dataset.vue]
  const props = JSON.parse(el.dataset.props || '{}')
  createApp({
    render: () => h(components.VThemeProvider, { withBackground: false }, () => h(component, props))
  }).use(vuetify).mount(el)
})
