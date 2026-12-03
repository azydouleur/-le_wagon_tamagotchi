import { Controller } from "@hotwired/stimulus"

// Keeps the conversation scrolled to the latest message (AI chat).
// Watches the messages list: new bubbles (Turbo Stream append) and streamed
// text (Turbo Stream update) both change its content.
//
// <div id="messages" data-controller="chat-scroll"> ... </div>
export default class extends Controller {
  // If the player scrolled up to read older messages, don't pull them down.
  static NEAR_BOTTOM_PX = 80

  connect() {
    this.scrollToBottom()
    document.fonts?.ready.then(() => this.scrollToBottom())
    this.observer = new MutationObserver(() => {
      if (this.wasNearBottom) this.scrollToBottom()
    })
    this.observer.observe(this.element, { childList: true, subtree: true, characterData: true })

    this.wasNearBottom = true
    this.onScroll = () => { this.wasNearBottom = this.isNearBottom() }
    this.element.addEventListener("scroll", this.onScroll, { passive: true })
  }

  disconnect() {
    this.observer?.disconnect()
    this.element.removeEventListener("scroll", this.onScroll)
  }

  scrollToBottom() {
    this.element.scrollTop = this.element.scrollHeight
  }

  isNearBottom() {
    const { scrollTop, scrollHeight, clientHeight } = this.element
    return scrollHeight - scrollTop - clientHeight < this.constructor.NEAR_BOTTOM_PX
  }
}
