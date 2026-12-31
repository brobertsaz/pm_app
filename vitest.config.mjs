import Vue from 'unplugin-vue/vite'
import { defineConfig } from 'vitest/config'

// Unit and component tests. What needs a real browser (dragging, live updates) is in spec/system.
export default defineConfig({
  plugins: [Vue()],
  test: {
    environment: 'jsdom',
    include: ['spec/javascript/**/*.test.js'],
    setupFiles: ['spec/javascript/setup.js'],
    restoreMocks: true,
    coverage: { include: ['app/javascript/**'], reportsDirectory: 'coverage/javascript', reporter: ['text', 'html'] }
  }
})
