import { computed } from 'vue'
import { useTheme } from 'vuetify'

export const DARK_MODE_KEY = 'pm-app-dark-mode'

export function initialDarkMode() {
  const saved = localStorage.getItem(DARK_MODE_KEY)
  return saved === null ? window.matchMedia('(prefers-color-scheme: dark)').matches : saved === 'true'
}

export function useDarkMode() {
  const theme = useTheme()
  const isDark = computed(() => theme.global.current.value.dark)

  const toggleDarkMode = () => {
    theme.global.name.value = isDark.value ? 'light' : 'dark'
    localStorage.setItem(DARK_MODE_KEY, String(isDark.value))
    document.documentElement.dataset.theme = theme.global.name.value
  }

  return { isDark, toggleDarkMode }
}
