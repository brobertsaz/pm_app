import { describe, expect, it, vi } from 'vitest'
import api, { saving, tab } from '../../../app/javascript/lib/api'
import * as counts from '../../../app/javascript/lib/api'
import { refuse, serve } from '../helpers'

describe('api', () => {
  it('sends JSON with the page’s token and which tab it is', async () => {
    const calls = serve({ 'POST /boards': { id: 1 } })
    expect(await api('POST', '/boards', { board: { name: 'Shop' } })).toEqual({ id: 1 })
    expect(calls[0].body).toEqual({ board: { name: 'Shop' } })
    expect(calls[0].headers).toMatchObject({ 'X-CSRF-Token': 'csrf', 'X-Tab': tab, 'Content-Type': 'application/json' })
  })

  it('leaves the type of an upload to the browser', async () => {
    const calls = serve({ 'POST /files': {} })
    await api('POST', '/files', new FormData())
    expect(calls[0].headers).not.toHaveProperty('Content-Type')
    expect(calls[0].body).toBeInstanceOf(FormData)
  })

  it('counts changes while they are being saved, also ones that fail, but not reads', async () => {
    serve({ 'GET /a': {}, 'PATCH /a': refuse('No') })
    const before = counts.saves
    await api('GET', '/a')
    expect(counts.saves).toBe(before)
    const change = api('PATCH', '/a', {})
    expect([saving.value, counts.saves]).toEqual([1, before + 1])
    await expect(change).rejects.toThrow('No')
    expect(saving.value).toBe(0)
  })

  it('has something to show for every failure', async () => {
    serve({ 'GET /gone': refuse(undefined, 404) })
    await expect(api('GET', '/gone')).rejects.toMatchObject({ message: "That didn't work. Try again.", status: 404 })
    vi.stubGlobal('fetch', async () => new Response('<h1>Broken</h1>', { status: 500 }))
    await expect(api('GET', '/')).rejects.toThrow("That didn't work. Try again.")
    vi.stubGlobal('fetch', async () => { throw new TypeError('Failed to fetch') })
    await expect(api('GET', '/')).rejects.toThrow('You seem to be offline')
  })

  it('has nothing to return for an empty answer', async () => {
    serve({ 'DELETE /a': null })
    expect(await api('DELETE', '/a')).toBeNull()
  })
})
