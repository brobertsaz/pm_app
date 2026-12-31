import { mount } from '@vue/test-utils'
import { expect, it, vi } from 'vitest'
import Toast from '../../../app/javascript/components/Toast.vue'
import { showToast, toast } from '../../../app/javascript/lib/toast'

it('goes by itself, later when there is something to undo', () => {
  vi.useFakeTimers()
  showToast('Saved')
  vi.advanceTimersByTime(4000)
  showToast('Archived', () => {}) // starts the clock again
  vi.advanceTimersByTime(7000)
  expect(toast.text).toBe('Archived')
  vi.advanceTimersByTime(1000)
  expect(toast).toEqual({ text: '', undo: null })
})

it('undoes once, and shows above everything only while it has something to say', async () => {
  const undo = vi.fn()
  const page = mount(Toast)
  showToast('Archived', undo)
  await page.vm.$nextTick()
  expect(page.find('.toast').element.dataset.showing).toBe('true')
  await page.find('button').trigger('click')
  expect(undo).toHaveBeenCalledOnce()
  expect(page.find('.toast').element.dataset.showing).toBeUndefined()
})
