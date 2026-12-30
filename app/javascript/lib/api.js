import axios from 'axios'

const api = axios.create()

api.interceptors.request.use((config) => {
  config.headers['X-CSRF-Token'] = document.querySelector('meta[name="csrf-token"]')?.content
  return config
})

export default api
