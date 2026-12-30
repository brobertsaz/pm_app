<template>
  <!-- A popover, so it shows above an open card dialog instead of behind it -->
  <div ref="el" class="toast" popover="manual" role="status">
    {{ toast.text }}
    <button v-if="toast.undo" @click="undo">Undo</button>
    <button v-else @click="hideToast">Dismiss</button>
  </div>
</template>

<script setup>
import { ref, watch } from 'vue'
import { hideToast, toast } from '../lib/toast'

const el = ref(null)

watch(() => [toast.text, toast.undo], () => {
  el.value.hidePopover()
  if (toast.text) el.value.showPopover()
}, { flush: 'post' })

const undo = () => {
  const action = toast.undo
  hideToast()
  action()
}
</script>
