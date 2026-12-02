import { Controller } from "@hotwired/stimulus"

const CODE_LINES = [
  "def feed(pet)",
  "pet.hunger -= 10",
  "end",
  "@pet.level_up!",
  "if answer.correct?",
  "xp += 5",
  "puts \"yum!\"",
  "has_many :lessons",
  "return :happy"
]

// [links in %, oben in %, Verzögerung in Sekunden]
const STARS = [[12, 14, 0], [82, 10, 0.8], [20, 40, 1.6], [88, 44, 0.4],
               [8, 70, 2], [78, 66, 1.2], [50, 6, 2.2], [30, 58, 0.6]]

// Nur seitlich und unten, nie hinter dem Titel
const SPOTS = [[5, 32], [60, 36], [4, 50], [62, 55], [6, 68], [58, 72], [8, 86], [55, 90]]

export default class extends Controller {
  static targets = ["stars", "code"]

  connect() {
    this.starsTarget.innerHTML = ""
    this.codeTarget.innerHTML = ""
    this.addStars()
    this.spawnLine()
    this.timer = setInterval(() => this.spawnLine(), 2000)
  }

  disconnect() {
    clearInterval(this.timer)
  }

  happy() {
    this.element.classList.add("is-happy")
  }

  normal() {
    this.element.classList.remove("is-happy")
  }

  addStars() {
    STARS.forEach(([x, y, delay]) => {
      const star = document.createElement("span")
      star.className = "home__star"
      star.style.left = `${x}%`
      star.style.top = `${y}%`
      star.style.animationDelay = `${delay}s`
      this.starsTarget.appendChild(star)
    })
  }

  spawnLine() {
    const [x, y] = SPOTS[Math.floor(Math.random() * SPOTS.length)]
    const text = CODE_LINES[Math.floor(Math.random() * CODE_LINES.length)]

    const line = document.createElement("div")
    line.className = "home__code-line"
    line.style.left = `${x}%`
    line.style.top = `${y}%`
    this.codeTarget.appendChild(line)

    let i = 0
    const typing = setInterval(() => {
      i++
      line.textContent = text.slice(0, i) + (i < text.length ? "_" : "")
      if (i >= text.length) {
        clearInterval(typing)
        setTimeout(() => { line.style.opacity = 0 }, 1800)
        setTimeout(() => line.remove(), 3200)
      }
    }, 70)
  }
}
