import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

export default class extends Controller {
  static targets = ["clock", "invite", "copy"]

  clockTargetConnected(clock) {
    clearInterval(this.interval)
    this.clock = clock
    const deadline = performance.now() + Number(clock.dataset.remainingMs)
    const tick = () => {
      const seconds = Math.max(0, Math.ceil((deadline - performance.now()) / 1000))
      clock.textContent = `${seconds}s`
      if (seconds === 0) {
        clearInterval(this.interval)
        Turbo.visit(window.location.href, { action: "replace" })
      }
    }

    this.interval = setInterval(tick, 200)
    tick()
  }

  clockTargetDisconnected(clock) {
    if (this.clock === clock) clearInterval(this.interval)
  }

  keepAnswer(event) {
    // Keep an unsubmitted choice on opponent updates of this round only.
    if (event.target === event.currentTarget && event.detail.newElement?.id === event.target.id) {
      event.preventDefault()
    }
  }

  async copyInvite() {
    try {
      await navigator.clipboard.writeText(this.inviteTarget.value)
      this.copyTarget.textContent = "Copied"
    } catch {
      this.inviteTarget.focus()
      this.inviteTarget.select()
    }
  }
}
