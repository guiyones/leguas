import { Controller } from "@hotwired/stimulus"

// Voltar no navegador antes de o frame responder: o Turbo deixa a resposta atrasada cancelar a
// volta e trocar o endereço no histórico. Sem o src, ele cancela o pedido do frame e, se a
// resposta já chegou, não a transforma em visita. A página da volta traz um frame novo.
export default class extends Controller {
  cancel() {
    this.element.removeAttribute("src")
  }
}
