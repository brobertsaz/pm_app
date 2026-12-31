import { enableAutoUnmount } from '@vue/test-utils'
import { afterEach, beforeEach, vi } from 'vitest'
import { hideToast } from '../../app/javascript/lib/toast'

// What jsdom leaves out
HTMLDialogElement.prototype.showModal = function () { this.open = true }
HTMLDialogElement.prototype.close = function () { this.open = false }
HTMLElement.prototype.showPopover = function () { this.dataset.showing = 'true' }
HTMLElement.prototype.hidePopover = function () { delete this.dataset.showing }
Element.prototype.scrollIntoView = () => {}
// Reduced motion, so changes happen at once
window.matchMedia = () => ({ matches: true })

enableAutoUnmount(afterEach)
beforeEach(() => {
  document.head.innerHTML = '<meta name="csrf-token" content="csrf"><meta name="application-name" content="Wobble">'
  document.body.innerHTML = ''
  localStorage.clear()
  window.history.replaceState(null, '', '/')
})
afterEach(() => {
  hideToast()
  vi.useRealTimers()
  vi.unstubAllGlobals()
})
