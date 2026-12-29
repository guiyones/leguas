import { Controller } from "@hotwired/stimulus"

// Busca as caminhadas novas no Strava ao abrir a tela. Se algo entrou,
// o servidor diz para onde ir (a página atualizada ou a celebração).
export default class extends Controller {
  static values = { url: String }

  async connect() {
    try {
      const response = await fetch(this.urlValue, {
        method: "POST",
        headers: {
          Accept: "application/json",
          "X-CSRF-Token": document.querySelector("meta[name=csrf-token]")?.content
        }
      })
      if (!response.ok) return

      const { visit } = await response.json()
      if (visit) this.#open(visit)
    } catch {
      // sem rede ou resposta vazia: a busca tenta de novo na próxima abertura
    }
  }

  // As telas guardadas para o voltar do navegador, esta inclusive, são de antes da busca.
  #open(url) {
    Turbo.cache.clear()
    Turbo.visit(url, { shouldCacheSnapshot: false })
  }
}
