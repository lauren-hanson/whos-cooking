import { Controller } from "@hotwired/stimulus"

// A <dialog> loaded into the "modal" turbo-frame. Opens as soon as it arrives;
// closing (✕, Cancel, Esc, tapping the backdrop, the phone's Back) empties the
// frame so the trip page underneath is exactly as you left it.
//
// Back button: opening pushes one history entry, so Back closes the sheet
// instead of leaving the trip. Closing any other way steps back over that entry
// so history doesn't fill with dead entries. Those popstates belong to the
// sheet, so they're stopped before Turbo would treat them as a page restore
// (capture listeners on window run before Turbo's).
export default class extends Controller {
  connect() {
    if (!this.element.open) this.element.showModal()
    document.documentElement.classList.add("sheet-open")

    history.pushState({ sheet: true }, "", location.href)
    this.hasHistoryEntry = true
    this.onPopState = (event) => {
      if (!this.hasHistoryEntry) return
      this.hasHistoryEntry = false
      event.stopImmediatePropagation()
      this.element.close()
    }
    window.addEventListener("popstate", this.onPopState, true)
  }

  disconnect() {
    window.removeEventListener("popstate", this.onPopState, true)
    document.documentElement.classList.remove("sheet-open")
  }

  close(event) {
    event?.preventDefault()
    this.element.close()
  }

  // A form inside the sheet saved. Turbo has already replaced the sheet's
  // history entry with the refreshed trip (forms use data-turbo-action
  // "replace"), so step back over it without letting Turbo restore the old page.
  submitted(event) {
    if (!event.detail.success) return
    if (this.hasHistoryEntry) {
      this.hasHistoryEntry = false
      this.stepBackQuietly()
    }
    this.close()
  }

  backdrop(event) {
    if (event.target === this.element) this.close()
  }

  // The dialog's "close" event, however it was closed.
  cleared() {
    document.documentElement.classList.remove("sheet-open")
    if (this.hasHistoryEntry) {
      this.hasHistoryEntry = false
      this.stepBackQuietly()
    }
    const frame = this.element.closest("turbo-frame")
    if (frame) {
      frame.removeAttribute("src")
      frame.replaceChildren()
    }
  }

  stepBackQuietly() {
    const swallow = (event) => {
      event.stopImmediatePropagation()
      window.removeEventListener("popstate", swallow, true)
    }
    window.addEventListener("popstate", swallow, true)
    history.back()
  }
}
