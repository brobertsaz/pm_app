<template>
  <dialog ref="el" :aria-label="label" @cancel.self.prevent="$emit('close')" @close="closed" @mousedown.self="closeOutside">
    <button class="icon-btn close" aria-label="Close" @click="$emit('close')"><Icon name="close" /></button>
    <slot></slot>
  </dialog>
</template>

<script setup>
import { onBeforeUnmount, onMounted, ref } from 'vue'
import Icon from './Icon.vue'

defineProps({ label: { type: String, required: true } })
const emit = defineEmits(['close'])

const el = ref(null)
let leaving = false

// The parent takes the dialog away, so that it can animate the change.
// The browser may still close it directly, on a second Escape.
const closed = () => { if (!leaving) emit('close') }

const closeOutside = ({ clientX: x, clientY: y }) => {
  const box = el.value.getBoundingClientRect()
  if (x < box.left || x > box.right || y < box.top || y > box.bottom) emit('close')
}

onMounted(() => el.value.showModal())
onBeforeUnmount(() => {
  leaving = true
  el.value.close() // returns focus to whatever opened it
})
</script>

<style scoped>
.close { position: absolute; top: 16px; right: 16px; }
</style>
