import { ref } from 'vue'

// How many changes are on their way to the server, and how many there have been since the page opened
export const saving = ref(0)
export let saves = 0

// Which page this is, so it isn't told about its own changes
export const tab = Math.random().toString(36).slice(2)

// Sends JSON (or a FormData upload) and returns the parsed reply. Throws an Error whose message can be shown.
export default async function api(method, url, body) {
  if (method === 'GET') return send(method, url)
  saves++
  saving.value++
  try {
    return await send(method, url, body)
  } finally {
    saving.value--
  }
}

async function send(method, url, body) {
  const upload = body instanceof FormData
  let response
  try {
    response = await fetch(url, {
      method,
      headers: {
        Accept: 'application/json',
        'X-Tab': tab,
        'X-CSRF-Token': document.querySelector('meta[name="csrf-token"]')?.content,
        ...(body && !upload && { 'Content-Type': 'application/json' })
      },
      body: upload ? body : body && JSON.stringify(body)
    })
  } catch {
    throw new Error("You seem to be offline. That wasn't saved.")
  }

  if (response.status === 401) window.location.reload() // signed out elsewhere; Rails sends them to sign in
  if (response.status === 204) return null
  const data = await response.json().catch(() => ({}))
  if (!response.ok) throw Object.assign(new Error(data.error || "That didn't work. Try again."), { status: response.status })
  return data
}
