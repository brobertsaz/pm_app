<template>
  <v-btn
    :icon="isDark ? 'mdi-weather-night' : 'mdi-white-balance-sunny'"
    :aria-label="isDark ? 'Switch to light mode' : 'Switch to dark mode'"
    variant="text"
    size="40"
    @click="toggleDarkMode"
  />
</template>

<script setup>
import { useDarkMode } from '../composables/useDarkMode'

const { isDark, toggleDarkMode } = useDarkMode()
</script>
