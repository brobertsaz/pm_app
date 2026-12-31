<template>
  <svg viewBox="0 0 20 20" width="18" height="18" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path :d="paths[name]" /></svg>
</template>

<script setup>
defineProps({ name: { type: String, required: true } })

const paths = {
  plus: 'M10 4v12M4 10h12',
  close: 'M5 5l10 10M15 5L5 15',
  more: 'M4.5 10h.01M10 10h.01M15.5 10h.01',
  check: 'M4 10.5l4 4 8-9',
  text: 'M4 6h12M4 10h12M4 14h7',
  comment: 'M4 4.5h12v9H9l-3.5 3v-3H4z',
  repeat: 'M4 9a5 5 0 015-5h6M13 2l2.5 2L13 6M16 11a5 5 0 01-5 5H5M7 14l-2.5 2L7 18',
  wait: 'M10 3.5a6.5 6.5 0 100 13 6.5 6.5 0 000-13zM10 6.5V10l2.5 1.5',
  calendar: 'M4 5.5h12v11H4zM4 9h12M7 3.5v3M13 3.5v3',
  file: 'M14 9l-5 5a2.5 2.5 0 01-3.5-3.5l6-6a1.8 1.8 0 012.5 2.5l-6 6'
}
</script>
