import { Controller } from "@hotwired/stimulus"

// Phone trip page: the tab bar switches between the Meals, Shopping and Supplies
// views. The view lives in the URL hash (#meals, #shopping, #supplies), so links
// and redirects can open one; an anchor to anything inside a view (a meal, the
// house notes) opens the view that holds it. Larger screens show every view
// (CSS), so this only changes what phones see.
export default class extends Controller {
  static targets = ["view", "tab"]

  connect() {
    this.sync = () => this.show(this.viewFromHash() || this.current || "meals")
    window.addEventListener("hashchange", this.sync)
    for (const e of ["turbo:load", "turbo:morph"]) document.addEventListener(e, this.sync)
    this.sync()
  }

  disconnect() {
    window.removeEventListener("hashchange", this.sync)
    for (const e of ["turbo:load", "turbo:morph"]) document.removeEventListener(e, this.sync)
  }

  // Tab bar: switch views without piling up history entries.
  go(event) {
    event.preventDefault()
    const name = event.currentTarget.dataset.view
    history.replaceState(history.state, "", `#${name}`)
    this.show(name)
    window.scrollTo({ top: 0 })
  }

  show(name) {
    this.current = name
    this.element.classList.add("js-views")
    this.viewTargets.forEach(v => v.classList.toggle("is-active", v.dataset.view === name))
    this.tabTargets.forEach(t => {
      if (t.dataset.view === name) t.setAttribute("aria-current", "page")
      else t.removeAttribute("aria-current")
    })
  }

  viewFromHash() {
    const id = decodeURIComponent(location.hash.slice(1))
    if (!id) return null
    if (this.viewTargets.some(v => v.dataset.view === id)) return id
    return document.getElementById(id)?.closest("[data-view]")?.dataset.view || null
  }
}
