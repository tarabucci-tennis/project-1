import { Controller } from "@hotwired/stimulus"

// Handles tab switching on the team show page.
// Click a tab → shows that section, hides the others.
//
// Also reads a ?tab=<name> query param on page load so other
// places in the app (like the bottom nav bar) can deep-link to a
// specific sub-tab without hardcoding indexes.
export default class extends Controller {
  static targets = ["tab", "panel"]

  connect() {
    // If the URL has ?tab=something, try to match it to a tab by name.
    // We match on the tab's text content (lowercased, substring match),
    // so ?tab=roster → "Roster" → index 2, etc.
    const wanted = new URL(window.location).searchParams.get("tab")
    if (wanted) {
      const needle = wanted.toLowerCase()
      const idx = this.tabTargets.findIndex((el) =>
        el.textContent.trim().toLowerCase().includes(needle)
      )
      if (idx >= 0) {
        this.showTab(idx)
        // Phones show one tab at a time too (owner, Dec 8 2026), so a
        // deep link from the bottom bar scrolls the tab bar into view
        // with the chosen tab open under it.
        if (window.matchMedia("(max-width: 720px)").matches && this.tabTargets[0]) {
          const bar = this.tabTargets[0].parentElement
          requestAnimationFrame(() => bar.scrollIntoView({ behavior: "smooth", block: "start" }))
        }
        return
      }
    }
    this.showTab(0)
  }

  switch(event) {
    event.preventDefault()
    const index = this.tabTargets.indexOf(event.currentTarget)
    this.showTab(index)
  }

  showTab(index) {
    this.tabTargets.forEach((tab, i) => {
      tab.classList.toggle("cr-subtab-active", i === index)
    })
    this.panelTargets.forEach((panel, i) => {
      panel.style.display = (i === index) ? "block" : "none"
    })
  }
}
