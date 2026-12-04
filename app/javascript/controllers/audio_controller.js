import { Controller } from "@hotwired/stimulus"

const SOUND_PREFERENCE = "tamagotme.sound.enabled"
const CLICKABLE = "a[href], button, input[type=submit], input[type=button], input[type=reset]"
const MUSIC_VOLUME = 0.22
const EFFECT_VOLUME = 0.58

export default class extends Controller {
  static targets = ["toggle", "status", "music", "effects"]
  static values = { effects: Object }

  initialize() {
    try {
      this.enabled = localStorage.getItem(SOUND_PREFERENCE) === "true"
    } catch {
      this.enabled = false
    }

    this.playedCues = new Set()
  }

  connect() {
    this.musicTarget.volume = MUSIC_VOLUME
    this.effectsTarget.volume = EFFECT_VOLUME
    this.toggleTarget.hidden = false
    this.updateToggle()
    this.pageChanged()
  }

  toggle() {
    this.enabled = !this.enabled
    this.updateToggle()

    try {
      localStorage.setItem(SOUND_PREFERENCE, String(this.enabled))
    } catch {
      // The control still works in this tab when storage is disabled.
    }

    if (this.enabled) {
      this.playMusic()
      this.playEffect("ui-click")
    } else {
      this.musicTarget.pause()
      this.effectsTarget.pause()
    }
  }

  click(event) {
    const control = event.target.closest(CLICKABLE)
    if (!control || this.element.contains(control) || control.matches(":disabled, [aria-disabled=true]")) return

    this.playMusic()
    this.playEffect(control.dataset.sound || "ui-click")
  }

  change(event) {
    if (event.target.matches("input.qcm-answer__input:checked")) {
      this.playMusic()
      this.playEffect("ui-select")
    }
  }

  pageChanged() {
    if (document.documentElement.hasAttribute("data-turbo-preview")) return

    this.playMusic()
    const cue = document.querySelector("[data-audio-cue-id]")
    if (cue && !this.playedCues.has(cue.dataset.audioCueId)) {
      this.playedCues.add(cue.dataset.audioCueId)
      this.playEffect(cue.dataset.audioCue)
    }

    const pet = document.querySelector("[data-tama-feeling]")
    if (!pet) return

    const feeling = pet.dataset.tamaFeeling
    if (this.feeling && this.feeling !== feeling) this.playEffect(`tama-${feeling.toLowerCase()}`)
    this.feeling = feeling
  }

  updateToggle() {
    this.toggleTarget.setAttribute("aria-pressed", String(this.enabled))
    this.statusTarget.textContent = this.enabled ? "on" : "off"
  }

  playMusic() {
    if (this.enabled && this.musicTarget.paused) {
      // If the browser needs a fresh gesture, the next click will retry.
      this.musicTarget.play().catch(() => {})
    }
  }

  playEffect(name) {
    const path = this.effectsValue[name]
    if (!this.enabled || typeof path !== "string") return

    const player = this.effectsTarget
    player.pause()
    if (player.getAttribute("src") === path) {
      player.currentTime = 0
    } else {
      player.src = path
    }
    player.play().catch(() => {})
  }
}
