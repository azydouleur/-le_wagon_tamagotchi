import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["pet"]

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

  // Password field focused: the pet closes its eyes and ducks behind the card
  hide() {
    this.lookAway()
    this.element.classList.add("is-hiding")
  }

  // Password field left: the pet pops back up with a bounce
  popUp() {
    // Wait a moment: if the user just jumped to the next password field
    // (e.g. "confirm password"), the pet stays hidden
    setTimeout(() => {
      if (this.element.querySelector("input[type=password]:focus")) return

      this.showPet()
    }, 0)
  }

  showPet() {
    this.lookBack()
    this.element.classList.remove("is-hiding")
    if (!this.hasPetTarget) return

    this.petTarget.classList.remove("is-popping")
    void this.petTarget.offsetWidth // restart the animation
    this.petTarget.classList.add("is-popping")
    this.petTarget.addEventListener("animationend", () => {
      this.petTarget.classList.remove("is-popping")
    }, { once: true })
  }
}
