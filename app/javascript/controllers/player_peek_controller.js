import { Controller } from "@hotwired/stimulus"

// Roster stats card (owner, Dec 8 2026). Computers: the card shows on hover
// (CSS only) and clicking the name opens the profile. Phones and tablets
// (no hover): the first tap on a name opens the card instead, with a
// "See full stats" button; tapping the name again, outside, or Esc closes it.
export default class extends Controller {
  static targets = ["name", "card"]

  connect() {
    this.outside = (e) => { if (!this.element.contains(e.target)) this.close() }
    this.esc = (e) => { if (e.key === "Escape") this.close() }
  }

  disconnect() { this.close() }

  tap(event) {
    if (window.matchMedia("(hover: hover)").matches) return
    event.preventDefault()
    this.element.classList.contains("is-open") ? this.close() : this.open()
  }

  open() {
    document.querySelectorAll(".cr-peek-wrap.is-open").forEach((el) => {
      if (el !== this.element) el.classList.remove("is-open")
    })
    this.element.classList.add("is-open")
    this.nameTarget.setAttribute("aria-expanded", "true")
    document.addEventListener("click", this.outside)
    document.addEventListener("keydown", this.esc)
  }

  close() {
    this.element.classList.remove("is-open")
    if (this.hasNameTarget) this.nameTarget.setAttribute("aria-expanded", "false")
    document.removeEventListener("click", this.outside)
    document.removeEventListener("keydown", this.esc)
  }
}
