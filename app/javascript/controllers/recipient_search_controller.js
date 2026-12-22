import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["id", "query", "results", "status"]
  static values = {
    url: String,
    minimumLength: { type: Number, default: 2 }
  }

  connect() {
    this.activeIndex = -1
  }

  disconnect() {
    clearTimeout(this.searchTimer)
    this.abortController?.abort()
  }

  search() {
    const query = this.queryTarget.value.trim()
    this.idTarget.value = ""
    this.clearResults()
    this.queryTarget.setAttribute("aria-expanded", "false")
    clearTimeout(this.searchTimer)
    this.abortController?.abort()

    if (query.length < this.minimumLengthValue) {
      this.statusTarget.textContent = `Escribe al menos ${this.minimumLengthValue} caracteres para buscar.`
      return
    }

    this.statusTarget.textContent = "Buscando destinatarios..."
    this.searchTimer = setTimeout(() => this.fetchRecipients(query), 250)
  }

  async fetchRecipients(query) {
    this.abortController = new AbortController()

    try {
      const url = new URL(this.urlValue, window.location.origin)
      url.searchParams.set("q", query)
      const response = await fetch(url, {
        headers: { Accept: "application/json" },
        signal: this.abortController.signal
      })

      if (!response.ok) throw new Error(`Recipient search failed: ${response.status}`)

      const recipients = await response.json()
      if (query !== this.queryTarget.value.trim()) return

      this.showResults(recipients)
    } catch (error) {
      if (error.name === "AbortError") return

      console.error(error)
      this.statusTarget.textContent = "No fue posible buscar destinatarios. Intenta nuevamente."
    }
  }

  showResults(recipients) {
    this.clearResults()

    if (recipients.length === 0) {
      this.statusTarget.textContent = "No se encontraron destinatarios."
      return
    }

    recipients.forEach((recipient, index) => {
      const option = document.createElement("button")
      option.type = "button"
      option.id = `recipient-search-option-${index}`
      option.className = "list-group-item list-group-item-action"
      option.setAttribute("role", "option")
      option.setAttribute("aria-selected", "false")
      option.textContent = recipient.label
      option.dataset.recipientSearchIdParam = recipient.id
      option.dataset.recipientSearchLabelParam = recipient.label
      option.dataset.action = "click->recipient-search#select"
      this.resultsTarget.append(option)
    })

    this.queryTarget.setAttribute("aria-expanded", "true")
    this.statusTarget.textContent = `${recipients.length} sugerencia(s). Usa las flechas para navegar.`
  }

  select(event) {
    this.idTarget.value = event.params.id
    this.queryTarget.value = event.params.label
    this.queryTarget.setAttribute("aria-expanded", "false")
    this.statusTarget.textContent = "Destinatario seleccionado."
    this.clearResults()
  }

  navigate(event) {
    const options = Array.from(this.resultsTarget.querySelectorAll('[role="option"]'))
    if (options.length === 0) return

    if (event.key === "ArrowDown" || event.key === "ArrowUp") {
      event.preventDefault()
      const direction = event.key === "ArrowDown" ? 1 : -1
      this.activeIndex = this.activeIndex < 0
        ? (direction === 1 ? 0 : options.length - 1)
        : (this.activeIndex + direction + options.length) % options.length
      options.forEach((option, index) => {
        const active = index === this.activeIndex
        option.classList.toggle("active", active)
        option.setAttribute("aria-selected", active.toString())
      })
      this.queryTarget.setAttribute("aria-activedescendant", options[this.activeIndex].id)
    } else if (event.key === "Enter" && this.activeIndex >= 0) {
      event.preventDefault()
      options[this.activeIndex].click()
    } else if (event.key === "Escape") {
      this.queryTarget.setAttribute("aria-expanded", "false")
      this.clearResults()
    }
  }

  clearResults() {
    this.resultsTarget.replaceChildren()
    this.activeIndex = -1
    this.queryTarget.removeAttribute("aria-activedescendant")
  }
}
