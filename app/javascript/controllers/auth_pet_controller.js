import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  lookAway() {
    this.element.classList.add("is-looking-away")
  }

  lookBack() {
    this.element.classList.remove("is-looking-away")
  }

  happy() {
    this.element.classList.add("is-happy")
  }

  normal() {
    this.element.classList.remove("is-happy")
  }
}
