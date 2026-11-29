import { Controller } from "@hotwired/stimulus"

// Confirmation messages: shown near the bottom where your eyes are, then fade away.
export default class extends Controller {
  connect() {
    this.timer = setTimeout(() => this.dismiss(), 4500)
  }

  disconnect() {
    clearTimeout(this.timer)
  }

  dismiss() {
    this.element.classList.add("leaving")
    setTimeout(() => this.element.remove(), 250)
  }
}
