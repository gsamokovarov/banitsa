import { Controller } from "@hotwired/stimulus"

const SLOTS = ["front", "next", "previous"]
const TURN = { duration: 600, easing: "ease-in-out" }

// Connects to data-controller="gallery"
export default class extends Controller {
  static targets = ["image", "counter", "overlay", "print"]
  static values = {
    urls: Array,
    interval: { type: Number, default: 5000 },
  }

  connect() {
    this.index = 0
    this.prints = [...this.printTargets]
    this.show()
    this.startTimer()
  }

  disconnect() {
    clearInterval(this.timer)
  }

  open() {
    clearInterval(this.timer)
    this.overlayTarget.showModal()
  }

  close() {
    this.overlayTarget.close()
  }

  closed() {
    this.startTimer()
  }

  swipeStart(event) {
    this.multiTouch = event.touches.length > 1
    if (this.multiTouch) return

    const touch = event.changedTouches[0]
    this.swipeStartX = touch.clientX
    this.swipeStartY = touch.clientY
  }

  swipeEnd(event) {
    if (this.multiTouch || event.touches.length > 0) return
    if (window.visualViewport && window.visualViewport.scale > 1) return

    const touch = event.changedTouches[0]
    const deltaX = touch.clientX - this.swipeStartX
    const deltaY = touch.clientY - this.swipeStartY

    // Ignore taps and mostly-vertical gestures (those are page scrolls).
    if (Math.abs(deltaX) < 40 || Math.abs(deltaX) < Math.abs(deltaY)) return

    if (deltaX < 0) this.next()
    else this.previous()
  }

  next() {
    this.turn(1)
    this.startTimer()
  }

  previous() {
    this.turn(-1)
    this.startTimer()
  }

  startTimer() {
    clearInterval(this.timer)

    if (this.urlsValue.length > 1 && !this.overlayTarget.open) {
      this.timer = setInterval(() => this.next(), this.intervalValue)
    }
  }

  // Going forward puts the front print at the back of the pile, going backward brings it back on top.
  turn(direction) {
    if (this.urlsValue.length < 2) return

    const poses = new Map(this.prints.map((print) => [print, this.poseOf(print)]))

    if (direction > 0) this.prints.push(this.prints.shift())
    else this.prints.unshift(this.prints.pop())

    this.index = this.indexAt(direction)
    this.show()
    this.animateTurn(direction, poses)
  }

  show() {
    const urls = [0, 1, -1].map((offset) => this.urlsValue[this.indexAt(offset)])

    this.prints.forEach((print, i) => {
      print.dataset.slot = SLOTS[i]
      if (print.getAttribute("src") !== urls[i]) print.src = urls[i]
    })
    this.imageTargets.forEach((image) => (image.src = urls[0]))
    this.counterTargets.forEach((counter) => {
      counter.textContent = `${this.index + 1} / ${this.urlsValue.length}`
    })
  }

  animateTurn(direction, poses) {
    this.prints.forEach((print) => print.getAnimations().forEach((animation) => animation.cancel()))

    if (this.overlayTarget.open) return
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return

    const forward = direction > 0
    const turned = forward ? this.prints.at(-1) : this.prints[0]
    const replaced = this.prints.length > 2 && (forward ? this.prints[1] : this.prints[2])
    const [startZ, endZ] = forward ? [30, 10] : [-5, 30]
    const aside = { translate: "-80%", rotate: "-8deg", offset: 0.5 }

    this.prints.forEach((print) => {
      if (print === turned) {
        print.animate([
          { ...poses.get(print), zIndex: startZ, offset: 0 },
          { ...aside, zIndex: startZ },
          { ...aside, zIndex: endZ },
          { zIndex: endZ, offset: 1 },
        ], TURN)
      } else if (print === replaced) {
        print.animate([{ opacity: 0, zIndex: -10, offset: 0 }, { zIndex: -10, offset: 1 }], TURN)
      } else {
        print.animate([{ ...poses.get(print), offset: 0 }], TURN)
      }
    })
  }

  poseOf(print) {
    const { translate, rotate } = getComputedStyle(print)
    return { translate, rotate }
  }

  indexAt(offset) {
    const length = this.urlsValue.length
    return (this.index + offset + length) % length
  }
}
