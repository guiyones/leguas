import { Controller } from "@hotwired/stimulus"

// O Turbo não segue links de dentro de um SVG: neles o href é um objeto, e não um texto, e a
// página recarrega inteira. Dentro de um turbo-frame, este abre o link nele, como o Turbo faria.
export default class extends Controller {
  visit(event) {
    const frame = this.element.closest("turbo-frame")

    if (frame && !this.#opensElsewhere(event)) {
      const link = event.currentTarget

      event.preventDefault()
      event.stopPropagation()
      Turbo.visit(link.getAttribute("href"), { frame: frame.id, action: link.dataset.turboAction })
    }
  }

  #opensElsewhere(event) {
    return event.metaKey || event.ctrlKey || event.shiftKey || event.altKey
  }
}
