import { Controller } from "@hotwired/stimulus"

// Phone trip view: a week strip of day tabs, showing one day's meals at a time.
// Larger screens show every day side by side (CSS hides the strip there).
// The chosen day survives live refreshes and reloads during this visit.
export default class extends Controller {
  static targets = ["tab", "panel"]
  static values = { default: String, key: String }

  connect() {
    this.selected = this.dayFromHash() || this.stored() || this.defaultValue
    this.apply()
    this.reapply = () => this.apply()
    this.onHash = () => { const d = this.dayFromHash(); if (d) { this.selected = d; this.apply() } }
    document.addEventListener("turbo:morph", this.reapply)
    window.addEventListener("hashchange", this.onHash)
  }

  disconnect() {
    document.removeEventListener("turbo:morph", this.reapply)
    window.removeEventListener("hashchange", this.onHash)
  }

  select(event) {
    this.selected = event.currentTarget.dataset.date
    this.store()
    this.apply()
  }

  // Arrow keys move between days, as in any tab list.
  key(event) {
    const dir = { ArrowRight: 1, ArrowLeft: -1 }[event.key]
    if (!dir) return
    const i = this.tabTargets.findIndex(t => t.dataset.date === this.selected)
    const next = this.tabTargets[i + dir]
    if (!next) return
    event.preventDefault()
    this.selected = next.dataset.date
    this.store()
    this.apply()
    next.focus()
  }

  apply() {
    this.element.classList.add("js-days")
    if (!this.panelTargets.some(p => p.dataset.date === this.selected)) this.selected = this.defaultValue
    this.tabTargets.forEach(tab => {
      const on = tab.dataset.date === this.selected
      tab.setAttribute("aria-selected", on)
      tab.tabIndex = on ? 0 : -1
      if (on) tab.scrollIntoView({ block: "nearest", inline: "nearest" })
    })
    this.panelTargets.forEach(p => p.classList.toggle("is-active", p.dataset.date === this.selected))
  }

  dayFromHash() {
    const id = decodeURIComponent(location.hash.slice(1))
    if (!id) return null
    const panel = document.getElementById(id)?.closest("[data-days-target='panel']")
    return panel?.dataset.date || null
  }

  stored() {
    try { return sessionStorage.getItem(`wc-day-${this.keyValue}`) } catch { return null }
  }

  store() {
    try { sessionStorage.setItem(`wc-day-${this.keyValue}`, this.selected) } catch {}
  }
}
