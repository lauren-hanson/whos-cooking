import { Controller } from "@hotwired/stimulus"

// Copies text (a link or the shopping list) and offers the phone's share sheet when available.
export default class extends Controller {
  static targets = ["source", "button", "share"]
  static values = { text: String, title: String }

  connect() {
    if (this.hasShareTarget) this.shareTarget.hidden = !navigator.share
  }

  get text() {
    if (this.hasTextValue && this.textValue) return this.textValue
    return this.sourceTarget.value ?? this.sourceTarget.textContent
  }

  async copy() {
    const label = this.buttonTarget.textContent
    try {
      await navigator.clipboard.writeText(this.text)
      this.buttonTarget.textContent = "Copied"
    } catch {
      if (this.hasSourceTarget && this.sourceTarget.select) this.sourceTarget.select()
      this.buttonTarget.textContent = "Select and copy"
    }
    setTimeout(() => (this.buttonTarget.textContent = label), 1800)
  }

  // Phones: open the share sheet. Elsewhere: copy the link.
  shareOrCopy() {
    if (navigator.share) this.share()
    else this.copy()
  }

  share() {
    navigator.share?.({ title: this.titleValue, text: this.titleValue, url: this.text }).catch(() => {})
  }
}
