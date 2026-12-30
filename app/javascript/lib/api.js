// Sends JSON (or a FormData upload) and returns the parsed reply. Throws an Error whose message can be shown.
export default async function api(method, url, body) {
  const upload = body instanceof FormData
  let response
  try {
    response = await fetch(url, {
      method,
      headers: {
        Accept: 'application/json',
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
  if (!response.ok) throw new Error(data.error || "That didn't work. Try again.")
  return data
}
