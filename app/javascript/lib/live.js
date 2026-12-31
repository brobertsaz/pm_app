import { createConsumer } from '@rails/actioncable'
import { tab } from './api'

// Calls `changed` whenever someone else changes this board. Also on every (re)connection, for what was missed in between,
// and when this person is no longer on the board. Returns a function that stops it.
export function watchBoard(id, changed) {
  const consumer = createConsumer()
  consumer.subscriptions.create({ channel: 'BoardChannel', id }, {
    connected: changed,
    disconnected: changed, // the server hangs up on someone who is taken off a board
    rejected: changed,
    received: (news) => { if (news.tab !== tab) changed() }
  })
  return () => consumer.disconnect()
}
