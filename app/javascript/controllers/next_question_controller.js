import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// Leaves the colored answer on screen, then loads the next question.
export default class extends Controller {
  static values = { url: String, delay: { type: Number, default: 1000 } }

  connect() {
    this.timeout = setTimeout(() => Turbo.visit(this.urlValue, { action: "replace" }), this.delayValue)
  }

  disconnect() {
    clearTimeout(this.timeout)
  }
}
