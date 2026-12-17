import { Controller } from "@hotwired/stimulus"

// Set Lineup: tap a player's name, then tap "Put … here" on the line you
// want her on. It just sets that line's dropdown (the dropdowns still work
// on their own). A player can only be on one line, so placing her moves her
// off any other line. Each name shows the line she's on.
export default class extends Controller {
  static targets = ["chip", "select", "spot", "pair", "order"]
  static values = { pairs: Object, ratings: Object }

  connect() {
    this.picked = null
    this.refresh()
  }

  pick(event) {
    const id = event.currentTarget.dataset.userId
    this.picked = this.picked === id ? null : id
    this.refresh()
  }

  place(event) {
    if (!this.picked) return
    const select = event.currentTarget.closest(".cr-lineup-slot-row").querySelector("select")
    this.selectTargets.forEach((s) => {
      if (s !== select && s.value === this.picked) this._set(s, "")
    })
    this._set(select, this.picked)
    this.picked = null
    this.refresh()
  }

  // × next to a spot: take that player off this line.
  clear(event) {
    this._set(event.currentTarget.closest(".cr-lineup-slot-row").querySelector("select"), "")
    this.refresh()
  }

  // Clear lineup: empty every spot (saved only when the captain saves).
  clearAll() {
    if (!window.confirm("Take every player off this lineup? Nothing is saved until you press Save Draft or Post Lineup.")) return
    this.selectTargets.forEach((s) => this._set(s, ""))
    this.picked = null
    this.refresh()
  }

  // A dropdown changed by hand: keep the names' line tags in step.
  changed() {
    this.refresh()
  }

  refresh() {
    this.element.classList.toggle("is-picking", !!this.picked)
    const pickedChip = this.chipTargets.find((c) => c.dataset.userId === this.picked)
    const first = pickedChip ? pickedChip.dataset.first : ""

    this.chipTargets.forEach((chip) => {
      chip.classList.toggle("is-picked", chip.dataset.userId === this.picked)
      chip.setAttribute("aria-pressed", chip.dataset.userId === this.picked)
      const on = this.selectTargets.find((s) => s.value === chip.dataset.userId)
      const tag = chip.querySelector(".cr-lp-line")
      tag.textContent = on ? on.dataset.line : ""
      tag.hidden = !on
    })
    this.spotTargets.forEach((spot) => {
      spot.hidden = !this.picked
      spot.textContent = `Put ${first} here`
    })
    this.pairTargets.forEach((pair) => this._showPair(pair))
    this._showOrder()
  }

  // Rating order (owner, Dec 13 2026): higher-rated players usually play the
  // higher lines. A warning only; the captain can still save any lineup.
  // Compares doubles lines by the pair's average USTA rating (both partners
  // need a rating) and singles lines by the player's rating.
  _showOrder() {
    if (!this.hasOrderTarget) return
    const lines = []
    this.selectTargets.forEach((s) => {
      const label = s.dataset.line
      let line = lines.find((l) => l.label === label)
      if (!line) { line = { label, ids: [], size: 0 }; lines.push(line) }
      line.size += 1
      if (/^\d+$/.test(s.value)) line.ids.push(s.value)
    })
    const strength = (line) => {
      if (line.ids.length !== line.size) return null
      const r = line.ids.map((id) => this.ratingsValue[id])
      if (r.some((x) => typeof x !== "number")) return null
      return r.reduce((a, b) => a + b, 0) / r.length
    }
    const fmt = (n) => (Math.round(n * 100) / 100).toFixed(2).replace(/0$/, "")
    const warnings = []
    for (const kind of ["S", "D"]) {
      const same = lines.filter((l) => l.label.endsWith(kind)).map((l) => ({ ...l, avg: strength(l) }))
      for (let i = 0; i < same.length; i++) {
        for (let j = i + 1; j < same.length; j++) {
          const hi = same[i], lo = same[j]
          if (hi.avg != null && lo.avg != null && lo.avg > hi.avg) {
            const what = kind === "D" ? "pair" : "player"
            warnings.push(`${lo.label} (${fmt(lo.avg)}) is a higher-rated ${what} than ${hi.label} (${fmt(hi.avg)}).`)
          }
        }
      }
    }
    const box = this.orderTarget
    box.hidden = warnings.length === 0
    box.querySelector(".cr-lineup-order-list").textContent = warnings.slice(0, 3).join(" ")
  }

  // Next to a doubles line: how the two picked partners have done together
  // on this team, or that they haven't played together yet.
  _showPair(pair) {
    const ids = [...pair.closest(".cr-lineup-line-card").querySelectorAll("select")]
      .map((s) => s.value).filter((v) => /^\d+$/.test(v))
    if (ids.length !== 2) { pair.hidden = true; return }
    const rec = this.pairsValue[ids.map(Number).sort((a, b) => a - b).join("-")]
    pair.classList.toggle("is-new", !rec)
    pair.textContent = rec
      ? `Together ${rec.w}–${rec.l}${rec.court ? ` · usually ${rec.court}` : ""}`
      : "First time together"
    pair.hidden = false
  }

  _set(select, value) {
    select.value = value
    select.dispatchEvent(new Event("change", { bubbles: true }))
  }
}
