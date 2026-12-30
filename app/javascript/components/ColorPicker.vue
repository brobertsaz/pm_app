<template>
  <fieldset>
    <legend class="visually-hidden">Colour</legend>
    <label v-for="color in COLORS" :key="color" :class="`tint-${color}`">
      <input type="radio" class="visually-hidden" :name="name" :value="color" :checked="color === modelValue" @change="$emit('update:modelValue', color)">
      <span class="visually-hidden">{{ color }}</span>
      <Icon v-if="color === modelValue" name="check" />
    </label>
  </fieldset>
</template>

<script setup>
import { useId } from 'vue'
import COLORS from '../lib/colors'
import Icon from './Icon.vue'

defineProps({ modelValue: { type: String, required: true } })
defineEmits(['update:modelValue'])
const name = useId()
</script>

<style scoped>
fieldset { display: flex; flex-wrap: wrap; gap: 6px; margin: 0; padding: 0; border: 0; }
label { position: relative; display: grid; place-items: center; width: 32px; height: 32px; border-radius: 8px; background: var(--tint); color: var(--on-tint); cursor: pointer; }
label:has(:focus-visible) { outline: 2px solid var(--accent); outline-offset: 2px; }
</style>
