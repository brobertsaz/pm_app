import { reactive } from 'vue'

export const toast = reactive({ text: '', undo: null })

let timer
export function showToast(text, undo = null) {
  clearTimeout(timer)
  Object.assign(toast, { text, undo })
  timer = setTimeout(hideToast, undo ? 8000 : 5000)
}

export function hideToast() {
  Object.assign(toast, { text: '', undo: null })
}
