<template>
  <v-app>
    <header class="page-head"><h1>Search</h1></header>
      <v-row align="center" class="mb-4">
        <v-col cols="12" md="8">
          <v-text-field
            v-model="searchQuery"
            placeholder="Search projects and tasks..."
            prepend-inner-icon="mdi-magnify"
            variant="outlined"
            density="compact"
            clearable
            @input="debouncedSearch"
            @keyup.enter="performSearch"
          />
        </v-col>
        <v-col cols="12" md="4" class="text-right">
          <v-btn
            @click="showAdvancedFilters = !showAdvancedFilters"
            variant="outlined"
            size="small"
            :prepend-icon="showAdvancedFilters ? 'mdi-filter-off' : 'mdi-filter-outline'"
          >
            {{ showAdvancedFilters ? 'Hide Filters' : 'Show Filters' }}
          </v-btn>
        </v-col>
      </v-row>

      <!-- Advanced Filters Section -->
      <v-expand-transition>
        <div v-show="showAdvancedFilters" class="mb-6">
          <v-divider class="mb-4" />

          <v-row>
            <!-- Status Filter -->
            <v-col cols="12" sm="6" md="3">
              <v-select
                v-model="filters.status"
                :items="statusOptions"
                label="Status"
                variant="outlined"
                density="compact"
                clearable
                multiple
              />
            </v-col>

            <!-- Priority Filter -->
            <v-col cols="12" sm="6" md="3">
              <v-select
                v-model="filters.priority"
                :items="priorityOptions"
                label="Priority"
                variant="outlined"
                density="compact"
                clearable
                multiple
              />
            </v-col>

            <!-- Assigned User Filter -->
            <v-col cols="12" sm="6" md="3">
              <v-autocomplete
                v-model="filters.assignedUser"
                :items="users"
                item-title="full_name"
                item-value="id"
                label="Assigned To"
                variant="outlined"
                density="compact"
                clearable
              />
            </v-col>

            <!-- Tags Filter -->
            <v-col cols="12" sm="6" md="3">
              <v-autocomplete
                v-model="filters.tags"
                :items="tags"
                item-title="name"
                item-value="id"
                label="Tags"
                variant="outlined"
                density="compact"
                clearable
                multiple
              />
            </v-col>
          </v-row>

          <!-- Date Range Filter -->
          <v-row class="mt-2">
            <v-col cols="12" sm="6">
              <v-text-field
                v-model="filters.startDate"
                label="Start Date"
                type="date"
                variant="outlined"
                density="compact"
              />
            </v-col>
            <v-col cols="12" sm="6">
              <v-text-field
                v-model="filters.endDate"
                label="End Date"
                type="date"
                variant="outlined"
                density="compact"
              />
            </v-col>
          </v-row>

          <!-- Search Type -->
          <v-row class="mt-2">
            <v-col cols="12">
              <v-btn-toggle
                v-model="filters.searchType"
                variant="outlined"
                divided
              >
                <v-btn value="all" text="All">All</v-btn>
                <v-btn value="projects" text="Projects">Projects</v-btn>
                <v-btn value="tasks" text="Tasks">Tasks</v-btn>
              </v-btn-toggle>
            </v-col>
          </v-row>

          <!-- Filter Actions -->
          <v-row class="mt-4">
            <v-col>
              <v-btn
                @click="performSearch"
                variant="flat"
                color="primary"
                prepend-icon="mdi-magnify"
              >
                Search
              </v-btn>
              <v-btn
                @click="clearFilters"
                variant="text"
                class="ml-2"
              >
                Clear Filters
              </v-btn>
            </v-col>
          </v-row>
        </div>
      </v-expand-transition>

      <!-- Recent Searches -->
      <v-row v-if="recentSearches.length > 0 && !loading" class="mb-4">
        <v-col cols="12">
          <div class="text-subtitle-2 mb-2">Recent searches</div>
          <div class="d-flex flex-wrap gap-2">
            <v-chip
              v-for="search in recentSearches"
              :key="search"
              @click="searchQuery = search; performSearch()"
              closable
              @click:close="removeRecentSearch(search)"
              variant="outlined"
              size="small"
            >
              {{ search }}
            </v-chip>
          </div>
        </v-col>
      </v-row>

      <!-- Quick Filters -->
      <v-row v-if="!loading && results.length === 0 && searchQuery === ''" class="mb-4">
        <v-col cols="12">
          <div class="text-subtitle-2 mb-2">Show me</div>
          <v-btn-group class="d-flex flex-wrap">
            <v-btn
              @click="quickFilterMyTasks"
              size="small"
              variant="outlined"
              prepend-icon="mdi-check-circle"
            >
              Open tasks
            </v-btn>
            <v-btn
              @click="quickFilterHighPriority"
              size="small"
              variant="outlined"
              prepend-icon="mdi-alert-circle"
            >
              High priority
            </v-btn>
            <v-btn
              @click="quickFilterOverdue"
              size="small"
              variant="outlined"
              prepend-icon="mdi-calendar-alert"
            >
              Overdue
            </v-btn>
            <v-btn
              @click="quickFilterInProgress"
              size="small"
              variant="outlined"
              prepend-icon="mdi-progress-check"
            >
              In progress
            </v-btn>
          </v-btn-group>
        </v-col>
      </v-row>

      <!-- Loading State -->
      <v-row v-if="loading">
        <v-col cols="12" class="text-center">
          <v-progress-circular
            indeterminate
            color="primary"
          />
        </v-col>
      </v-row>

      <!-- Search Results -->
      <template v-if="!loading && results.length > 0">
        <section v-if="projectResults.length" class="results">
          <h2>Projects</h2>
          <ul class="panel">
            <li v-for="project in projectResults" :key="project.id">
              <a :href="`/projects/${project.id}`"><Highlight :text="project.name" /></a>
              <span class="muted"><Highlight :text="project.description" /></span>
              <span class="state muted">{{ project.status }}</span>
            </li>
          </ul>
        </section>
        <section v-if="taskResults.length" class="results">
          <h2>Tasks</h2>
          <ul class="panel">
            <li v-for="task in taskResults" :key="task.id">
              <a :href="`/projects/${task.project_id}`"><Highlight :text="task.title" /></a>
              <span class="muted">{{ task.project_name }}</span>
              <span class="state" :class="isLate(task) ? 'is-late' : 'muted'">{{ task.status === 'Done' ? 'Done' : dueLabel(task) || task.status }}</span>
            </li>
          </ul>
        </section>
      </template>

      <!-- No Results Message -->
      <v-row v-if="!loading && searchQuery && results.length === 0">
        <v-col cols="12" class="text-center py-8">
          <v-icon size="48" class="mb-4 text-disabled">
            mdi-magnify-off
          </v-icon>
          <p class="text-h6 text-disabled">No results found</p>
          <p class="text-body-2 text-disabled">Try adjusting your search or filters</p>
        </v-col>
      </v-row>
  </v-app>
</template>

<script setup>
import { ref, computed, onMounted, h } from 'vue'
import axios from 'axios'
import { dueLabel, isLate, toDay } from '../lib/tasks'

// State
const searchQuery = ref('')
const showAdvancedFilters = ref(false)
const loading = ref(false)
const results = ref([])
const recentSearches = ref([])
const users = ref([])
const tags = ref([])

// Filter state
const filters = ref({
  status: [],
  priority: [],
  assignedUser: null,
  tags: [],
  startDate: '',
  endDate: '',
  searchType: 'all'
})

// Options
const statusOptions = [
  'To Do',
  'In Progress',
  'Done',
  'Not Started',
  'Completed',
  'On Hold'
]

const priorityOptions = [
  'Low',
  'Medium',
  'High'
]

// Computed
const projectResults = computed(() => {
  return results.value.filter(r => r.type === 'project')
})

const taskResults = computed(() => {
  return results.value.filter(r => r.type === 'task')
})

// Methods
const debouncedSearch = (() => {
  let timeoutId
  return () => {
    clearTimeout(timeoutId)
    timeoutId = setTimeout(performSearch, 300)
  }
})()

const performSearch = async () => {
  if (!searchQuery.value.trim() && Object.values(filters.value).every(v => !v || v.length === 0)) {
    results.value = []
    return
  }

  loading.value = true
  try {
    const response = await axios.get('/api/v1/search', {
      params: {
        q: searchQuery.value,
        status: filters.value.status,
        priority: filters.value.priority,
        tags: filters.value.tags,
        assigned_user: filters.value.assignedUser,
        start_date: filters.value.startDate,
        end_date: filters.value.endDate,
        search_type: filters.value.searchType
      }
    })

    results.value = response.data.results || []

    // Add to recent searches if new search
    if (searchQuery.value && !recentSearches.value.includes(searchQuery.value)) {
      recentSearches.value.unshift(searchQuery.value)
      // Keep only last 10 searches
      if (recentSearches.value.length > 10) {
        recentSearches.value.pop()
      }
      localStorage.setItem('recent-searches', JSON.stringify(recentSearches.value))
    }
  } catch (error) {
    console.error('Search error:', error)
  } finally {
    loading.value = false
  }
}

const clearFilters = () => {
  searchQuery.value = ''
  filters.value = {
    status: [],
    priority: [],
    assignedUser: null,
    tags: [],
    startDate: '',
    endDate: '',
    searchType: 'all'
  }
  results.value = []
}

const removeRecentSearch = (search) => {
  const index = recentSearches.value.indexOf(search)
  if (index > -1) {
    recentSearches.value.splice(index, 1)
    localStorage.setItem('recent-searches', JSON.stringify(recentSearches.value))
  }
}

const quickFilterMyTasks = () => {
  filters.value.status = ['In Progress', 'To Do']
  showAdvancedFilters.value = true
  performSearch()
}

const quickFilterHighPriority = () => {
  filters.value.priority = ['High']
  showAdvancedFilters.value = true
  performSearch()
}

const quickFilterOverdue = () => {
  const yesterday = new Date()
  yesterday.setDate(yesterday.getDate() - 1)
  filters.value.endDate = toDay(yesterday)
  filters.value.status = ['To Do', 'In Progress']
  filters.value.searchType = 'tasks'
  showAdvancedFilters.value = true
  performSearch()
}

const quickFilterInProgress = () => {
  filters.value.status = ['In Progress']
  showAdvancedFilters.value = true
  performSearch()
}

// Splitting on a capture group puts the matches at odd indexes
const Highlight = ({ text }) => {
  if (!text || !searchQuery.value) return text
  const escaped = searchQuery.value.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')
  return text.split(new RegExp(`(${escaped})`, 'gi')).map((part, i) => (i % 2 ? h('mark', part) : part))
}

const loadRecentSearches = () => {
  const saved = localStorage.getItem('recent-searches')
  if (saved) {
    try {
      recentSearches.value = JSON.parse(saved)
    } catch (e) {
      console.error('Error loading recent searches:', e)
    }
  }
}

const loadUsers = async () => {
  try {
    const response = await axios.get('/api/v1/users')
    users.value = response.data || []
  } catch (error) {
    console.error('Error loading users:', error)
  }
}

const loadTags = async () => {
  try {
    const response = await axios.get('/api/v1/tags')
    tags.value = response.data || []
  } catch (error) {
    console.error('Error loading tags:', error)
  }
}

// Initialize
onMounted(() => {
  // The top bar's search box lands here with ?q=
  const query = new URLSearchParams(window.location.search).get('q')
  if (query) {
    searchQuery.value = query
    performSearch()
  }
  loadRecentSearches()
  loadUsers()
  loadTags()
})
</script>

<style scoped>
.results { margin-top: 24px; }
.results h2 { margin-bottom: 10px; font-size: 1.125rem; }
.results ul { margin: 0; padding: 0; list-style: none; }
.results li { display: grid; grid-template-columns: minmax(0, 1fr) auto; gap: 0 16px; padding: 12px 16px; }
.results li + li { border-top: 1px solid var(--rule); }
.results a { font-weight: 500; text-decoration: none; }
.results a:hover { text-decoration: underline; }
.results .muted { grid-column: 1; font-size: 0.9375rem; }
.results .state { grid-column: 2; grid-row: 1 / span 2; align-self: center; font-size: 0.9375rem; }
:deep(mark), :deep(.highlight) { background: var(--accent-soft); color: inherit; }
</style>
