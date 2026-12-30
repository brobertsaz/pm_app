import { ref } from 'vue'
import { createConsumer } from '@rails/actioncable'

let consumer

export function useWebSocket() {
  const connectionStatus = ref('disconnected')
  const subscriptions = new Map()
  const handlers = new Map()

  const connect = () => {
    consumer ||= createConsumer()
  }

  const subscribe = (channel, params = {}) => {
    connect()
    const key = `${channel}:${JSON.stringify(params)}`
    if (!subscriptions.has(key)) {
      subscriptions.set(key, consumer.subscriptions.create({ channel, ...params }, {
        connected: () => { connectionStatus.value = 'connected' },
        disconnected: () => { connectionStatus.value = 'disconnected' },
        received: (data) => handlers.get(channel)?.(data)
      }))
    }
    return subscriptions.get(key)
  }

  const unsubscribe = (channel, params = {}) => {
    const key = `${channel}:${JSON.stringify(params)}`
    subscriptions.get(key)?.unsubscribe()
    subscriptions.delete(key)
  }

  // One handler per channel, so re-registering never duplicates updates
  const onMessage = (channel, handler) => handlers.set(channel, handler)

  const disconnect = () => {
    subscriptions.forEach((subscription) => subscription.unsubscribe())
    subscriptions.clear()
  }

  const isHealthy = () => connectionStatus.value === 'connected'

  return { connect, disconnect, subscribe, unsubscribe, onMessage, connectionStatus, isHealthy }
}
