import { Controller } from "@hotwired/stimulus"

// Confirmations near the thumb. The container is turbo-permanent, so it stays a
// stable live region that screen readers announce; each page's flash messages
// arrive in a hidden #flash list and are moved in here after every render.
// Notices fade after 5s (paused while hovered or focused); errors stay until dismissed.
export default class extends Controller {
  connect() {
    this.pull = this.pull.bind(this)
    for (const e of ["turbo:load", "turbo:render", "turbo:morph"]) document.addEventListener(e, this.pull)
    this.pull()
  }

  disconnect() {
    for (const e of ["turbo:load", "turbo:render", "turbo:morph"]) document.removeEventListener(e, this.pull)
  }

  pull() {
    const box = document.getElementById("flash")
    if (!box || !box.children.length) return
    const items = [...box.children]
    box.replaceChildren()
    items.forEach(item => this.show(item.textContent, item.dataset.kind))
  }

  show(text, kind) {
    const alert = kind === "alert"
    const toast = document.createElement("div")
    toast.className = `toast ${alert ? "warn" : "ok"}`
    toast.setAttribute("role", alert ? "alert" : "status")
    const message = document.createElement("span")
    message.textContent = text
    const close = document.createElement("button")
    close.type = "button"
    close.className = "toast-x"
    close.setAttribute("aria-label", "Dismiss")
    close.textContent = "×"
    close.addEventListener("click", () => this.dismiss(toast))
    toast.append(message, close)
    this.element.append(toast)
    while (this.element.children.length > 3) this.element.firstElementChild.remove()
    if (!alert) this.autohide(toast)
  }

  autohide(toast) {
    let timer
    const start = () => { timer = setTimeout(() => this.dismiss(toast), 5000) }
    const stop = () => clearTimeout(timer)
    toast.addEventListener("pointerenter", stop)
    toast.addEventListener("pointerleave", start)
    toast.addEventListener("focusin", stop)
    toast.addEventListener("focusout", start)
    start()
  }

  dismiss(toast) {
    toast.classList.add("leaving")
    setTimeout(() => toast.remove(), 250)
  }
}
