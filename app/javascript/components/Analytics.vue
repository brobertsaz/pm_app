<template>
  <v-app>
    <header class="page-head">
      <h1>Reports</h1>
      <div class="page-actions"><ExportMenu v-if="projectPerformance.length" :show-time-entry-options="hasTime" /></div>
    </header>

    <section v-if="loaded && !projectPerformance.length" class="panel empty">
      <h2>Nothing to report yet</h2>
      <p>Progress shows up here once you have a project with some tasks.</p>
      <v-btn color="primary" height="44" href="/projects/new">Create a project</v-btn>
    </section>

    <template v-else>
      <dl class="stats">
        <div><dd>{{ stats.completedTasks }} of {{ stats.taskCount }}</dd><dt>tasks done</dt></div>
        <div><dd>{{ stats.completedProjects }} of {{ stats.projectCount }}</dd><dt>projects completed</dt></div>
      </dl>

      <v-tabs v-if="hasTime || hasTeam" v-model="activeTab" color="primary" class="mb-6">
        <v-tab value="projects">Progress</v-tab>
        <v-tab v-if="hasTime" value="time">Time</v-tab>
        <v-tab v-if="hasTeam" value="team">Team</v-tab>
      </v-tabs>

      <div v-show="activeTab === 'projects'" class="progress-view">
        <section>
          <h2>By project</h2>
          <table>
            <thead><tr><th>Project</th><th>Done</th><th>In progress</th><th>To do</th></tr></thead>
            <tbody>
              <tr v-for="project in projectPerformance" :key="project.id">
                <td>
                  <a :href="`/projects/${project.id}`">{{ project.name }}</a>
                  <div class="progress"><span :style="{ width: `${project.completion_percentage}%` }"></span></div>
                </td>
                <td>{{ project.completed_tasks }}</td><td>{{ project.in_progress_tasks }}</td><td>{{ project.to_do_tasks }}</td>
              </tr>
            </tbody>
          </table>
        </section>

        <section>
          <div class="page-head">
            <h2>Tasks left over time</h2>
            <v-select v-model="selectedProject" :items="projectPerformance" item-title="name" item-value="id" label="Project" density="compact" max-width="240" hide-details @update:model-value="loadBurndownChart" />
          </div>
          <div class="range">
            <v-text-field v-model="startDate" label="From" type="date" density="compact" hide-details @change="loadBurndownChart" />
            <v-text-field v-model="endDate" label="To" type="date" density="compact" hide-details @change="loadBurndownChart" />
          </div>
          <canvas v-if="burndownConfig" v-chart="burndownConfig" role="img" aria-label="Tasks left each day compared with an even pace"></canvas>
        </section>

        <section>
          <h2>Recent activity</h2>
          <ActivityTimeline :activities="activities" />
        </section>
      </div>

      <section v-if="hasTime" v-show="activeTab === 'time'">
        <div class="range">
          <v-text-field v-model="startDate" label="From" type="date" density="compact" hide-details @change="fetchTimeReports" />
          <v-text-field v-model="endDate" label="To" type="date" density="compact" hide-details @change="fetchTimeReports" />
          <v-btn variant="outlined" height="40" @click="exportTimeData">Export</v-btn>
        </div>
        <p class="mb-4">{{ timeData.total_hours }} hours logged</p>
        <v-data-table :headers="timeHeaders" :items="timeData.projects_time" class="mb-6" />
        <v-data-table :headers="userTimeHeaders" :items="timeData.users_time" />
      </section>

      <section v-if="hasTeam" v-show="activeTab === 'team'">
        <v-btn variant="outlined" height="40" class="mb-4" @click="exportTeamData">Export</v-btn>
        <div v-for="project in teamProductivity.filter((p) => p.team_members.length)" :key="project.project_id" class="mb-6">
          <h2>{{ project.project_name }}</h2>
          <v-data-table :headers="teamHeaders" :items="project.team_members" />
        </div>
      </section>
    </template>
  </v-app>
</template>

<script setup>
import { ref, computed, onMounted } from 'vue'
import axios from 'axios'
import ChartJS from 'chart.js/auto'
import { useDarkMode } from '../composables/useDarkMode'
import { formatDay, toDay } from '../lib/tasks'
import ActivityTimeline from './ActivityTimeline.vue'
import ExportMenu from './ExportMenu.vue'

// Refs

const stats = ref({
  projectCount: 0,
  taskCount: 0,
  completedProjects: 0,
  completedTasks: 0
})

const projectPerformance = ref([])
const timeData = ref({
  projects_time: [],
  users_time: [],
  total_hours: 0
})
const teamProductivity = ref([])
const burndownData = ref(null)

const activities = ref([])
const loaded = ref(false)

// Nothing in the app logs time or adds members yet, so these tabs appear only once such data exists
const hasTime = ref(false)
const hasTeam = computed(() => teamProductivity.value.some((p) => p.team_members.length))

const activeTab = ref('projects')
const monthAgo = new Date()
monthAgo.setMonth(monthAgo.getMonth() - 1)
const startDate = ref(toDay(monthAgo))
const endDate = ref(toDay(new Date()))
const selectedProject = ref(null)

const timeHeaders = [
  { title: 'Project', key: 'project_name', sortable: true },
  { title: 'Total Hours', key: 'total_hours', sortable: true },
  { title: 'Entries', key: 'entry_count', sortable: true },
  { title: 'Avg Hours', key: 'average_hours', sortable: true }
]

const userTimeHeaders = [
  { title: 'User', key: 'user_email', sortable: true },
  { title: 'Total Hours', key: 'total_hours', sortable: true },
  { title: 'Entries', key: 'entry_count', sortable: true },
  { title: 'Avg Hours', key: 'average_hours', sortable: true }
]

const teamHeaders = [
  { title: 'Member', key: 'user_email', sortable: true },
  { title: 'Completed', key: 'completed_tasks', sortable: true },
  { title: 'Total Tasks', key: 'total_tasks', sortable: true },
  { title: 'Completion Rate', key: 'completion_rate', sortable: true },
  { title: 'Time Logged', key: 'total_time_logged', sortable: true }
]

// Methods
const fetchStats = async () => {
  try {
    const response = await axios.get('/analytics.json')
    stats.value = {
      projectCount: response.data?.project_count || 0,
      taskCount: response.data?.task_count || 0,
      completedProjects: response.data?.completed_projects || 0,
      completedTasks: response.data?.completed_tasks || 0
    }
  } catch (error) {
    console.error('Error fetching stats:', error)
  }
}

const fetchProjectPerformance = async () => {
  try {
    const response = await axios.get('/analytics/project_performance')
    projectPerformance.value = response.data.projects
    if (projectPerformance.value.length > 0) {
      selectedProject.value = projectPerformance.value[0].id
      loadBurndownChart()
    }
  } catch (error) {
    console.error('Error fetching project performance:', error)
  } finally {
    loaded.value = true
  }
}

const fetchActivities = async () => {
  try {
    activities.value = (await axios.get('/dashboard.json')).data.recent_activities
  } catch (error) {
    console.error('Error fetching activity:', error)
  }
}

const fetchTimeReports = async () => {
  try {
    const response = await axios.get('/analytics/time_reports', {
      params: {
        start_date: startDate.value,
        end_date: endDate.value
      }
    })
    timeData.value = response.data
    // Stays on once seen, so an empty date range doesn't remove its own controls
    hasTime.value ||= response.data.users_time.length > 0
  } catch (error) {
    console.error('Error fetching time reports:', error)
  }
}

const fetchTeamProductivity = async () => {
  try {
    const response = await axios.get('/analytics/team_productivity')
    teamProductivity.value = response.data.team_productivity
  } catch (error) {
    console.error('Error fetching team productivity:', error)
  }
}

const loadBurndownChart = async () => {
  if (!selectedProject.value) return

  try {
    const response = await axios.get(`/analytics/burndown_chart`, {
      params: {
        project_id: selectedProject.value,
        start_date: startDate.value,
        end_date: endDate.value
      }
    })
    burndownData.value = response.data
  } catch (error) {
    console.error('Error fetching burndown chart:', error)
  }
}

const vChart = {
  mounted: (el, { value }) => { if (value) new ChartJS(el, value) },
  updated: (el, { value, oldValue }) => {
    if (value === oldValue) return
    ChartJS.getChart(el)?.destroy()
    if (value) new ChartJS(el, value)
  },
  unmounted: (el) => ChartJS.getChart(el)?.destroy()
}

const chart = (type, labels, datasets, options = {}) => ({ type, data: { labels, datasets }, options: { responsive: true, ...options } })

const { isDark } = useDarkMode()

const burndownConfig = computed(() => {
  if (!burndownData.value) return null
  void isDark.value // the colours below come from CSS, so redraw when the theme flips
  const css = getComputedStyle(document.documentElement)
  const [accent, muted, rule] = ['--accent', '--muted', '--rule'].map((name) => css.getPropertyValue(name).trim())
  const { actual_remaining: actual, ideal_remaining: ideal } = burndownData.value
  const dates = Object.keys(actual)
  const axis = { ticks: { color: muted, maxTicksLimit: 8, precision: 0 }, grid: { color: rule } }

  return chart('line', dates.map(formatDay), [
    { label: 'Tasks left', data: dates.map((d) => actual[d]), borderColor: accent, backgroundColor: accent, pointRadius: 0, stepped: true },
    { label: 'Even pace', data: dates.map((d) => ideal[d]), borderColor: muted, backgroundColor: muted, pointRadius: 0, borderDash: [5, 5] }
  ], {
    interaction: { mode: 'index', intersect: false },
    plugins: { legend: { labels: { color: muted, boxHeight: 1 } } },
    scales: { x: { ...axis, grid: { display: false } }, y: { ...axis, beginAtZero: true } }
  })
})

const exportTimeData = () => {
  const csv = generateCSV(timeData.value.projects_time, ['project_name', 'total_hours', 'entry_count', 'average_hours'])
  downloadCSV(csv, 'time-tracking.csv')
}

const exportTeamData = () => {
  const allMembers = []
  teamProductivity.value.forEach(project => {
    project.team_members.forEach(member => {
      allMembers.push({
        project_name: project.project_name,
        user_email: member.user_email,
        completed_tasks: member.completed_tasks,
        total_tasks: member.total_tasks,
        completion_rate: member.completion_rate,
        total_time_logged: member.total_time_logged
      })
    })
  })
  const csv = generateCSV(allMembers, ['project_name', 'user_email', 'completed_tasks', 'total_tasks', 'completion_rate', 'total_time_logged'])
  downloadCSV(csv, 'team-productivity.csv')
}

const generateCSV = (data, headers) => {
  const csvContent = [
    headers.join(','),
    ...data.map(row => headers.map(h => row[h]).join(','))
  ].join('\n')
  return csvContent
}

const downloadCSV = (csv, filename) => {
  const link = document.createElement('a')
  link.href = 'data:text/csv;charset=utf-8,' + encodeURIComponent(csv)
  link.download = filename
  link.click()
}

onMounted(() => {
  fetchStats()
  fetchProjectPerformance()
  fetchTimeReports()
  fetchTeamProductivity()
  fetchActivities()
})
</script>

<style scoped>
.stats { display: flex; flex-wrap: wrap; gap: 16px 48px; margin: 0 0 32px; }
.stats dd { margin: 0; font: 700 1.75rem/1.2 var(--font-display); letter-spacing: -0.02em; font-variant-numeric: tabular-nums; }
.stats dt { color: var(--muted); }
.stats div { display: flex; flex-direction: column; }
.progress-view { display: grid; gap: 48px; }
h2 { margin-bottom: 12px; }
section .page-head { margin-bottom: 12px; }
section .page-head h2 { margin: 0; }
.range { display: flex; flex-wrap: wrap; gap: 12px; margin-bottom: 16px; }
.range .v-text-field { flex: 0 1 180px; }
canvas { max-height: 320px; }
table { width: 100%; border-collapse: collapse; font-variant-numeric: tabular-nums; }
th { padding: 8px 0 8px 16px; color: var(--muted); font-size: 0.875rem; font-weight: 500; text-align: right; }
td { padding: 12px 0 12px 16px; border-top: 1px solid var(--rule); text-align: right; }
th:first-child, td:first-child { width: 55%; padding-left: 0; text-align: left; }
td a { font-weight: 500; text-decoration: none; }
td a:hover { text-decoration: underline; }
.progress { max-width: 320px; margin-top: 6px; }
</style>
