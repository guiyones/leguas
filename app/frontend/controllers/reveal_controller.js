import { Controller } from "@hotwired/stimulus"

// Traz para a tela o que a resposta quer mostrar. O Turbo volta ao topo depois de desenhar
// um formulário recusado, então a rolagem espera o quadro seguinte.
export default class extends Controller {
  connect() {
    requestAnimationFrame(() => this.element.scrollIntoView({ block: "nearest" }))
  }
}
