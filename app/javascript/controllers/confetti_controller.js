import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  connect() {
    // Launch confetti on page load
    setTimeout(() => {
      this.launchConfetti()
    }, 300)
  }

  launchConfetti() {
    const colors = ['#FFD700', '#FF6B6B', '#4ECDC4', '#45B7D1', '#96CEB4', '#FFEAA7', '#DDA0DD', '#98D8C8']
    const confettiCount = 50

    for (let i = 0; i < confettiCount; i++) {
      setTimeout(() => {
        this.createConfettiPiece(colors[Math.floor(Math.random() * colors.length)])
      }, i * 30)
    }
  }

  createConfettiPiece(color) {
    const confetti = document.createElement('div')
    confetti.className = 'confetti-piece'

    // Random emoji confetti
    const emojis = ['🌟', '⭐', '✨', '💫', '🎉', '🎊', '🌙', '💜']
    confetti.textContent = emojis[Math.floor(Math.random() * emojis.length)]

    // Random starting position
    const startX = Math.random() * window.innerWidth
    confetti.style.cssText = `
      position: fixed;
      left: ${startX}px;
      top: -20px;
      font-size: ${12 + Math.random() * 16}px;
      z-index: 1000;
      pointer-events: none;
      animation: confetti-fall ${2 + Math.random() * 2}s ease-out forwards;
    `

    document.body.appendChild(confetti)

    // Remove after animation
    setTimeout(() => {
      confetti.remove()
    }, 4000)
  }
}