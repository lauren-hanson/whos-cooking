import { Controller } from "@hotwired/stimulus"

// A <dialog> loaded into the "modal" turbo-frame. Opens as soon as it arrives;
// closing (✕, Cancel, Esc, tapping the backdrop) empties the frame so the trip
// page underneath is exactly as you left it.
export default class extends Controller {
  connect() {
    if (!this.element.open) this.element.showModal()
    document.documentElement.classList.add("sheet-open")
  }

  disconnect() {
    document.documentElement.classList.remove("sheet-open")
  }

  close(event) {
    event?.preventDefault()
    this.element.close()
  }

  // A form inside the sheet saved: close it so the refreshed trip shows through.
  submitted(event) {
    if (event.detail.success) this.close()
  }

  backdrop(event) {
    if (event.target === this.element) this.close()
  }

  cleared() {
    document.documentElement.classList.remove("sheet-open")
    const frame = this.element.closest("turbo-frame")
    if (frame) {
      frame.removeAttribute("src")
      frame.replaceChildren()
    }
  }
}
