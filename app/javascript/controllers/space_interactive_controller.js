import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["spaceElements"]

  connect() {
    // Add click handler to create shooting stars
    this.element.addEventListener('click', this.createShootingStar.bind(this))

    // Create periodic shooting stars
    this.startPeriodicStars()
  }

  disconnect() {
    if (this.starInterval) {
      clearInterval(this.starInterval)
    }
  }

  createShootingStar(event) {
    // Don't create stars when clicking on buttons or links
    if (event.target.closest('a, button, .modal')) {
      return
    }

    const star = document.createElement('div')
    star.className = 'shooting-star-click'
    star.textContent = '⭐'

    // Position the star at click location
    const rect = this.element.getBoundingClientRect()
    const x = event.clientX - rect.left
    const y = event.clientY - rect.top

    star.style.cssText = `
      position: absolute;
      left: ${x}px;
      top: ${y}px;
      font-size: 20px;
      z-index: 5;
      pointer-events: none;
      animation: star-burst 1s ease-out forwards;
    `

    this.spaceElementsTarget.appendChild(star)

    // Remove after animation
    setTimeout(() => {
      star.remove()
    }, 1000)

    // Add haptic feedback if available
    if (navigator.vibrate) {
      navigator.vibrate(10)
    }
  }

  startPeriodicStars() {
    // Create a new shooting star every 10-20 seconds
    const createRandomStar = () => {
      const delay = Math.random() * 10000 + 10000 // 10-20 seconds
      this.starInterval = setTimeout(() => {
        this.createRandomShootingStar()
        createRandomStar() // Schedule next one
      }, delay)
    }

    createRandomStar()
  }

  createRandomShootingStar() {
    const star = document.createElement('div')
    star.className = 'shooting-star-random'
    star.textContent = '✨'

    // Random starting position across the top
    const startX = Math.random() * 100
    star.style.cssText = `
      position: absolute;
      left: ${startX}%;
      top: -50px;
      font-size: 25px;
      z-index: 4;
      pointer-events: none;
      opacity: 0;
      animation: shooting-star-fall 6s ease-out forwards;
    `

    this.spaceElementsTarget.appendChild(star)

    // Remove after animation
    setTimeout(() => {
      star.remove()
    }, 6000)
  }
}