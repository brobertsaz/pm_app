<template>
  <v-app>
    <v-container>
      <v-row>
        <v-col cols="12">
          <v-card>
            <v-card-title class="text-h5">Analytics Dashboard</v-card-title>
            <v-card-subtitle>Project and team performance insights</v-card-subtitle>

            <v-card-text>
              <v-row class="mb-6">
                <v-col cols="12" sm="6" md="3">
                  <v-card variant="tonal" prepend-icon="mdi-briefcase" :title="String(stats.projectCount)" subtitle="Total Projects" />
                </v-col>
                <v-col cols="12" sm="6" md="3">
                  <v-card variant="tonal" prepend-icon="mdi-checkbox-marked-circle" :title="String(stats.taskCount)" subtitle="Total Tasks" />
                </v-col>
                <v-col cols="12" sm="6" md="3">
                  <v-card variant="tonal" prepend-icon="mdi-check-circle" :title="String(stats.completedProjects)" subtitle="Completed Projects" />
                </v-col>
                <v-col cols="12" sm="6" md="3">
                  <v-card variant="tonal" prepend-icon="mdi-check" :title="String(stats.completedTasks)" subtitle="Completed Tasks" />
                </v-col>
              </v-row>

              <v-divider class="my-6"></v-divider>

              <!-- Date Range Selector -->
              <v-row class="mb-6">
                <v-col cols="12" sm="6">
                  <v-text-field
                    v-model="startDate"
                    label="Start Date"
                    type="date"
                    @change="refreshTimeReports"
                  ></v-text-field>
                </v-col>
                <v-col cols="12" sm="6">
                  <v-text-field
                    v-model="endDate"
                    label="End Date"
                    type="date"
                    @change="refreshTimeReports"
                  ></v-text-field>
                </v-col>
              </v-row>

              <!-- Tabs for different analytics views -->
              <v-tabs v-model="activeTab">
                <v-tab value="projects">Project Performance</v-tab>
                <v-tab value="time">Time Tracking</v-tab>
                <v-tab value="team">Team Productivity</v-tab>
                <v-tab value="burndown">Burndown</v-tab>
              </v-tabs>

              <v-window v-model="activeTab">
                <!-- Project Performance Tab -->
                <v-window-item value="projects">
                  <v-card flat>
                    <v-card-text>
                      <div v-if="projectPerformance.length > 0">
                        <v-row>
                          <v-col cols="12" md="6">
                            <canvas v-chart="completionConfig"></canvas>
                          </v-col>
                          <v-col cols="12" md="6">
                            <canvas v-chart="statusConfig"></canvas>
                          </v-col>
                        </v-row>

                        <v-divider class="my-6"></v-divider>

                        <v-data-table
                          :headers="projectHeaders"
                          :items="projectPerformance"
                          class="elevation-1"
                        >
                          <template v-slot:item.completion_percentage="{ item }">
                            <v-progress-linear
                              :model-value="item.completion_percentage"
                              :color="getProgressColor(item.completion_percentage)"
                              class="ma-2"
                            ></v-progress-linear>
                          </template>
                          <template v-slot:item.status="{ item }">
                            <v-chip :color="getStatusColor(item.status)" size="small">
                              {{ item.status }}
                            </v-chip>
                          </template>
                        </v-data-table>
                      </div>
                      <v-alert v-else type="info">No project data available</v-alert>
                    </v-card-text>
                  </v-card>
                </v-window-item>

                <!-- Time Tracking Tab -->
                <v-window-item value="time">
                  <v-card flat>
                    <v-card-text>
                      <v-row>
                        <v-col cols="12" md="6">
                          <h3 class="text-subtitle1 mb-4">Time by Project</h3>
                          <canvas v-chart="projectTimeConfig"></canvas>
                        </v-col>
                        <v-col cols="12" md="6">
                          <h3 class="text-subtitle1 mb-4">Time by User</h3>
                          <canvas v-chart="userTimeConfig"></canvas>
                        </v-col>
                      </v-row>

                      <v-divider class="my-6"></v-divider>

                      <v-row>
                        <v-col cols="12">
                          <div class="text-h6 mb-4">Total Time Logged: {{ timeData.total_hours }} hours</div>
                          <v-data-table
                            :headers="timeHeaders"
                            :items="timeData.projects_time"
                            class="elevation-1 mb-6"
                          >
                            <template v-slot:top>
                              <v-toolbar flat>
                                <v-toolbar-title>Time by Project</v-toolbar-title>
                              </v-toolbar>
                            </template>
                          </v-data-table>

                          <v-data-table
                            :headers="userTimeHeaders"
                            :items="timeData.users_time"
                            class="elevation-1"
                          >
                            <template v-slot:top>
                              <v-toolbar flat>
                                <v-toolbar-title>Time by User</v-toolbar-title>
                              </v-toolbar>
                            </template>
                          </v-data-table>
                        </v-col>
                      </v-row>

                      <v-btn
                        color="primary"
                        @click="exportTimeData"
                        prepend-icon="mdi-download"
                        class="mt-4"
                      >
                        Export Time Data
                      </v-btn>
                    </v-card-text>
                  </v-card>
                </v-window-item>

                <!-- Team Productivity Tab -->
                <v-window-item value="team">
                  <v-card flat>
                    <v-card-text>
                      <div v-if="teamProductivity.length > 0">
                        <v-row v-for="project in teamProductivity" :key="project.project_id" class="mb-6">
                          <v-col cols="12">
                            <v-card>
                              <v-card-title>{{ project.project_name }}</v-card-title>
                              <v-card-text>
                                <v-data-table
                                  :headers="teamHeaders"
                                  :items="project.team_members"
                                  class="elevation-1"
                                >
                                  <template v-slot:item.completion_rate="{ item }">
                                    <v-progress-linear
                                      :value="item.completion_rate"
                                      :color="getProgressColor(item.completion_rate)"
                                      class="ma-2"
                                    ></v-progress-linear>
                                  </template>
                                </v-data-table>
                              </v-card-text>
                            </v-card>
                          </v-col>
                        </v-row>

                        <v-btn
                          color="primary"
                          @click="exportTeamData"
                          prepend-icon="mdi-download"
                          class="mt-4"
                        >
                          Export Team Data
                        </v-btn>
                      </div>
                      <v-alert v-else type="info">No team data available</v-alert>
                    </v-card-text>
                  </v-card>
                </v-window-item>

                <!-- Burndown Tab -->
                <v-window-item value="burndown">
                  <v-card flat>
                    <v-card-text>
                      <v-select
                        v-model="selectedProject"
                        :items="projectPerformance"
                        item-title="name"
                        item-value="id"
                        label="Select Project"
                        class="mb-4"
                        @update:model-value="loadBurndownChart"
                      ></v-select>

                      <div v-if="burndownData">
                        <canvas v-chart="burndownConfig"></canvas>
                        <v-divider class="my-4"></v-divider>
                        <v-alert type="info" class="mt-4">
                          <strong>{{ burndownData.project_name }}</strong><br>
                          Period: {{ burndownData.start_date }} to {{ burndownData.end_date }}<br>
                          Total Tasks: {{ burndownData.total_tasks }}
                        </v-alert>
                      </div>
                      <v-alert v-else type="warning">Select a project to view burndown chart</v-alert>
                    </v-card-text>
                  </v-card>
                </v-window-item>
              </v-window>
            </v-card-text>
          </v-card>
        </v-col>
      </v-row>
    </v-container>
  </v-app>
</template>

<script setup>
import { ref, computed, onMounted } from 'vue'
import axios from 'axios'
import ChartJS from 'chart.js/auto'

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

const activeTab = ref('projects')
const startDate = ref(new Date(new Date().setMonth(new Date().getMonth() - 1)).toISOString().split('T')[0])
const endDate = ref(new Date().toISOString().split('T')[0])
const selectedProject = ref(null)

const projectHeaders = [
  { title: 'Project', key: 'name', sortable: true },
  { title: 'Status', key: 'status', sortable: true },
  { title: 'Completion', key: 'completion_percentage', sortable: true },
  { title: 'Completed', key: 'completed_tasks', sortable: true },
  { title: 'Total Tasks', key: 'total_tasks', sortable: true }
]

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

const completionConfig = computed(() => chart('bar',
  projectPerformance.value.map(p => p.name),
  [{ label: 'Completion %', data: projectPerformance.value.map(p => p.completion_percentage), backgroundColor: '#4bc0c0' }],
  { scales: { y: { beginAtZero: true, max: 100 } } }))

const statusConfig = computed(() => chart('doughnut', ['To Do', 'In Progress', 'Done'], [{
  data: ['to_do_tasks', 'in_progress_tasks', 'completed_tasks'].map(key => projectPerformance.value.reduce((sum, p) => sum + p[key], 0)),
  backgroundColor: ['#9E9E9E', '#2196F3', '#4CAF50']
}]))

const hoursConfig = (rows, labelKey, color) => chart('bar', rows.map(r => r[labelKey]),
  [{ label: 'Hours', data: rows.map(r => Number(r.total_hours)), backgroundColor: color }])
const projectTimeConfig = computed(() => hoursConfig(timeData.value.projects_time, 'project_name', '#9966ff'))
const userTimeConfig = computed(() => hoursConfig(timeData.value.users_time, 'user_email', '#ff9f40'))

const burndownConfig = computed(() => {
  if (!burndownData.value) return null
  const dates = Object.keys(burndownData.value.actual_remaining)
  return chart('line', dates, [
    { label: 'Actual', data: dates.map(d => burndownData.value.actual_remaining[d]), borderColor: '#F44336' },
    { label: 'Ideal', data: dates.map(d => burndownData.value.ideal_remaining[d]), borderColor: '#4CAF50', borderDash: [5, 5] }
  ])
})

const refreshTimeReports = async () => {
  await fetchTimeReports()
}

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

const getStatusColor = (status) => {
  const colors = {
    'Not Started': 'grey',
    'In Progress': 'blue',
    'Completed': 'green',
    'On Hold': 'orange'
  }
  return colors[status] || 'grey'
}

const getProgressColor = (value) => {
  if (value >= 75) return 'success'
  if (value >= 50) return 'warning'
  if (value >= 25) return 'info'
  return 'error'
}

onMounted(() => {
  fetchStats()
  fetchProjectPerformance()
  fetchTimeReports()
  fetchTeamProductivity()
})
</script>

<style scoped>
.stat-card {
  margin-bottom: 20px;
}
</style>
