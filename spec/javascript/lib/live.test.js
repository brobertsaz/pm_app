import { expect, it, vi } from 'vitest'
import { tab } from '../../../app/javascript/lib/api'
import { watchBoard } from '../../../app/javascript/lib/live'

const cable = vi.hoisted(() => ({ disconnect: vi.fn(), create: vi.fn() }))
vi.mock('@rails/actioncable', () => ({ createConsumer: () => ({ subscriptions: { create: cable.create }, disconnect: cable.disconnect }) }))

it('reports other people’s changes and every change of connection, but not this tab’s own changes', () => {
  const changed = vi.fn()
  const stop = watchBoard(7, changed)
  const [channel, on] = cable.create.mock.calls[0]
  expect(channel).toEqual({ channel: 'BoardChannel', id: 7 })

  on.received({ tab })
  expect(changed).not.toHaveBeenCalled()
  on.received({ tab: 'another' })
  on.connected()
  on.disconnected()
  on.rejected()
  expect(changed).toHaveBeenCalledTimes(4)

  stop()
  expect(cable.disconnect).toHaveBeenCalledOnce()
})
