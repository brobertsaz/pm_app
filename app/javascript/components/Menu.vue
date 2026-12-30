<template>
  <details ref="el" @keydown.esc="close" @click="close">
    <summary class="icon-btn" :aria-label="label" @click.stop><Icon name="more" /></summary>
    <div class="items"><slot></slot></div>
  </details>
</template>

<script setup>
import { onMounted, onUnmounted, ref } from 'vue'
import Icon from './Icon.vue'

defineProps({ label: { type: String, required: true } })

const el = ref(null)
const close = () => { el.value.open = false }
const closeOutside = (event) => { if (!el.value.contains(event.target)) close() }
onMounted(() => document.addEventListener('pointerdown', closeOutside))
onUnmounted(() => document.removeEventListener('pointerdown', closeOutside))
</script>

<style scoped>
details { position: relative; }
summary { list-style: none; cursor: pointer; }
summary::-webkit-details-marker { display: none; }
.items { position: absolute; z-index: 5; top: 100%; right: 0; display: grid; min-width: 210px; padding: 6px; border: 1px solid var(--rule); border-radius: var(--radius-control); background: var(--surface); box-shadow: var(--shadow); }
.items :slotted(button) { min-height: 40px; padding: 0 12px; border: 0; border-radius: 6px; background: none; text-align: left; }
.items :slotted(button:hover) { background: var(--sunken); }
.items :slotted(button:disabled) { color: var(--muted); cursor: default; }
</style>
