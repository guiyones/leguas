import { Controller } from "@hotwired/stimulus"

// Um frame com turbo_action pede uma visita do Turbo depois de trocar de conteúdo, e ela cancela o
// que estiver em andamento: a volta do navegador, outra tela, a busca do Strava.
export default class extends Controller {
  // Voltar antes de o frame responder. Sem o src, o Turbo cancela o pedido do frame e, se a
  // resposta já chegou, não a transforma em visita. A página da volta traz um frame novo.
  cancel() {
    this.element.removeAttribute("src")
  }

  // A visita do próprio frame não faz falta: o conteúdo e o endereço já trocaram. Se o endereço
  // ainda é outro, a resposta não era do frame (como a tela de entrar), e a visita segue.
  skipOwn(event) {
    const { src } = this.element
    if (src && event.detail.url === src && location.href === src) event.preventDefault()
  }
}
