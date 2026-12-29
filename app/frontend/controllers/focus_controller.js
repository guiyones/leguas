import { Controller } from "@hotwired/stimulus"

// Recebe o foco ao entrar na página, sem rolar até ele. O autofocus rola.
export default class extends Controller {
  connect() {
    this.element.focus({ preventScroll: true })
  }
}
