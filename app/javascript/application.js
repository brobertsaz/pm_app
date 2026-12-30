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

const vuetify = createVuetify({ components, directives, theme: { defaultTheme: theme } })

// Mounts <div data-vue="Name" data-props='{...}'>; the shared Vuetify instance keeps themes in sync
const mounts = [...document.querySelectorAll('[data-vue]')]

mounts.forEach((el) => {
  const component = registry[el.dataset.vue]
  const props = JSON.parse(el.dataset.props || '{}')
  createApp({
    render: () => h(components.VThemeProvider, { withBackground: false }, () => h(component, props))
  }).use(vuetify).mount(el)
})
