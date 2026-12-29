import { Controller } from "@hotwired/stimulus"

// Leva a página até o elemento quando ela abre. Espera o quadro seguinte porque o Turbo
// volta a página para o topo logo depois de montar a tela.
export default class extends Controller {
  connect() {
    this.frame = requestAnimationFrame(() => {
      this.element.querySelector("summary")?.focus({ preventScroll: true })
      this.element.scrollIntoView({ block: "center" })
    })
  }

  disconnect() {
    cancelAnimationFrame(this.frame)
  }
}
