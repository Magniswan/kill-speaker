import { displayConfig } from 'speaker_control'

export function displayLayout() {
  try {
    const screen = JSON.parse(displayConfig()).screen
    const ratio = screen.width / screen.height
    if (ratio > 0) {
      return { compact: ratio < 1.6, viewport: ratio < 1.6 ? 360 : Math.ceil(250 * ratio) }
    }
  } catch (error) { /* Use the compact layout if firmware omits screen geometry. */ }
  return { compact: true, viewport: 360 }
}
