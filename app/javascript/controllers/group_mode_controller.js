import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["playerSelector", "crewCard"]

  connect() {
    // Bind the click outside handler
    this.handleClickOutside = this.handleClickOutside.bind(this)
  }

  showPlayerCount(event) {
    event.preventDefault()

    // Hide the crew card
    this.crewCardTarget.classList.add("hidden")

    // Show the player selector
    this.playerSelectorTarget.classList.remove("hidden")
    this.playerSelectorTarget.classList.add("fade-in")

    // Add click outside listener after a brief delay
    setTimeout(() => {
      document.addEventListener("click", this.handleClickOutside)
    }, 100)
  }

  hidePlayerCount() {
    // Show the crew card
    this.crewCardTarget.classList.remove("hidden")

    // Hide the player selector
    this.playerSelectorTarget.classList.add("hidden")

    // Remove click outside listener
    document.removeEventListener("click", this.handleClickOutside)
  }

  handleClickOutside(event) {
    // Check if click is outside the player selector
    if (!this.playerSelectorTarget.contains(event.target)) {
      this.hidePlayerCount()
    }
  }

  disconnect() {
    // Clean up event listener when controller is removed
    document.removeEventListener("click", this.handleClickOutside)
  }
}
