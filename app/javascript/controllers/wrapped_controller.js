import { Controller } from "@hotwired/stimulus";

export default class extends Controller {
  static targets = ["story", "slide", "bar", "fortuneText", "fortuneEmoji", "shareLabel", "confetti"];
  static values = { fortunes: Array, fortune: Number, year: Number, url: String };

  connect() {
    this.reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    this.index = -1;

    this.onKeydown = this.keydown.bind(this);
    this.onVisibility = () => this.pause(document.hidden);
    document.addEventListener("keydown", this.onKeydown);
    document.addEventListener("visibilitychange", this.onVisibility);

    this.element.classList.add("is-stories");
    this.show(0);
  }

  disconnect() {
    document.removeEventListener("keydown", this.onKeydown);
    document.removeEventListener("visibilitychange", this.onVisibility);
    clearTimeout(this.holdTimer);
    clearTimeout(this.celebrateTimer);
  }

  show(index) {
    index = Math.max(0, Math.min(index, this.slideTargets.length - 1));
    if (index === this.index) return;

    this.index = index;
    const slide = this.slideTargets[index];
    const duration = Number(slide.dataset.duration);

    this.slideTargets.forEach((target, i) => {
      target.classList.toggle("is-active", i === index);
      target.classList.toggle("is-past", i < index);
      target.inert = i !== index;
    });

    this.barTargets.forEach((bar, i) => {
      bar.classList.remove("is-running");
      bar.classList.toggle("is-done", i < index || (i === index && !duration));
      if (i === index && duration) {
        bar.style.setProperty("--duration", `${duration}ms`);
        void bar.offsetWidth;
        bar.classList.add("is-running");
      }
    });

    this.element.dataset.theme = slide.dataset.theme || "light";
    this.element.classList.toggle("is-last", index === this.slideTargets.length - 1);
    this.pause(false);
    this.countUp(slide);

    clearTimeout(this.celebrateTimer);
    if (slide.dataset.celebrate) {
      this.celebrateTimer = setTimeout(() => this.confetti(), Number(slide.dataset.celebrate));
    }
  }

  next() {
    this.show(this.index + 1);
  }

  prev() {
    this.show(this.index - 1);
  }

  skip() {
    this.show(this.slideTargets.length - 1);
  }

  replay() {
    this.element.classList.remove("is-broken", "is-revealed");
    this.resumeSpin();
    this.show(0);
  }

  ended(event) {
    if (event.target.closest(".bar") === this.barTargets[this.index]) this.next();
  }

  pause(paused) {
    this.element.classList.toggle("is-paused", paused);
  }

  keydown(event) {
    if (event.metaKey || event.ctrlKey || event.altKey) return;

    switch (event.key) {
      case "ArrowRight":
        this.next();
        break;
      case "ArrowLeft":
        this.prev();
        break;
      case " ":
        if (event.target.closest("button, a")) return;
        event.preventDefault();
        this.next();
        break;
      default:
        return;
    }
  }

  press(event) {
    if (event.button > 0 || event.target.closest("a, button")) return;

    this.pressed = true;
    this.held = false;
    this.startX = event.clientX;
    this.startY = event.clientY;
    this.holdTimer = setTimeout(() => {
      this.held = true;
      this.pause(true);
    }, 220);
  }

  drag(event) {
    if (!this.pressed || this.held) return;

    if (Math.hypot(event.clientX - this.startX, event.clientY - this.startY) > 10) {
      clearTimeout(this.holdTimer);
    }
  }

  release(event) {
    if (!this.pressed) return;

    this.pressed = false;
    clearTimeout(this.holdTimer);

    const dx = event.clientX - this.startX;
    const dy = event.clientY - this.startY;
    if (Math.abs(dx) > 40 && Math.abs(dx) > Math.abs(dy)) {
      dx < 0 ? this.next() : this.prev();
      if (this.held) this.pause(false);
      return;
    }

    if (Math.hypot(dx, dy) > 40) {
      if (this.held) this.pause(false);
      return;
    }

    if (this.held) {
      this.pause(false);
      return;
    }

    const rect = this.storyTarget.getBoundingClientRect();
    if (event.clientX - rect.left < rect.width * 0.3) {
      this.prev();
    } else {
      this.next();
    }
  }

  cancel() {
    if (!this.pressed) return;

    this.pressed = false;
    clearTimeout(this.holdTimer);
    if (this.held) this.pause(false);
  }

  tilt(event) {
    if (event.pointerType !== "mouse") return;

    const x = event.clientX / window.innerWidth - 0.5;
    const y = event.clientY / window.innerHeight - 0.5;
    this.setTilt(x, y);
  }

  orient(event) {
    if (event.gamma == null || event.beta == null) return;

    const x = Math.max(-1, Math.min(1, event.gamma / 45)) / 2;
    const y = Math.max(-1, Math.min(1, (event.beta - 45) / 45)) / 2;
    this.setTilt(x, y);
  }

  setTilt(x, y) {
    if (this.reducedMotion) return;

    this.element.style.setProperty("--tx", x.toFixed(3));
    this.element.style.setProperty("--ty", y.toFixed(3));
  }

  countUp(slide) {
    slide.querySelectorAll("[data-count]").forEach((element) => {
      const target = Number(element.dataset.count);
      const decimals = Number(element.dataset.decimals || 0);
      const format = (value) =>
        value.toLocaleString("en-US", { minimumFractionDigits: decimals, maximumFractionDigits: decimals });

      cancelAnimationFrame(element.countFrame);

      if (this.reducedMotion) {
        element.textContent = format(target);
        return;
      }

      const duration = 1600;
      const delay = 350;
      const start = performance.now() + delay;
      element.textContent = format(0);

      const step = (now) => {
        const progress = Math.max(0, Math.min(1, (now - start) / duration));
        const eased = progress === 1 ? 1 : 1 - Math.pow(2, -10 * progress);
        element.textContent = format(target * eased);
        if (progress < 1) element.countFrame = requestAnimationFrame(step);
      };
      element.countFrame = requestAnimationFrame(step);
    });
  }

  break() {
    if (this.element.classList.contains("is-broken")) return;

    this.settleSpin();
    this.element.classList.add("is-broken");
    setTimeout(() => {
      this.element.classList.add("is-revealed");
      this.confetti();
    }, this.reducedMotion ? 0 : 1200);
  }

  get fortuneSpinner() {
    return this.element.querySelector(".banitsa-scene--fortune .banitsa__spinner");
  }

  settleSpin() {
    const spinner = this.fortuneSpinner;
    const { transform } = getComputedStyle(spinner);
    const matrix = new DOMMatrixReadOnly(transform === "none" ? undefined : transform);
    const angle = (((Math.atan2(matrix.b, matrix.a) * 180) / Math.PI) + 360) % 360;

    spinner.style.animation = "none";
    spinner.style.transform = `rotateZ(${angle}deg)`;
    void spinner.offsetWidth;
    spinner.style.transition = "transform 0.7s cubic-bezier(0.2, 0.8, 0.3, 1)";
    spinner.style.transform = "rotateZ(360deg)";
  }

  resumeSpin() {
    this.fortuneSpinner.removeAttribute("style");
  }

  another() {
    const count = this.fortunesValue.length;
    if (count < 2) return;

    let index = this.fortuneValue;
    while (index === this.fortuneValue) index = Math.floor(Math.random() * count);
    this.fortuneValue = index;

    const { text, emoji } = this.fortunesValue[index];
    this.element.classList.remove("is-broken", "is-revealed");
    this.resumeSpin();

    setTimeout(() => {
      this.fortuneTextTarget.textContent = text;
      this.fortuneEmojiTarget.textContent = emoji;
      this.break();
    }, 450);
  }

  async share() {
    const { text, emoji } = this.fortunesValue[this.fortuneValue];
    const message = `My banitsa fortune for ${this.yearValue}: „${text}“ ${emoji} Break off your piece:`;

    if (navigator.share) {
      try {
        await navigator.share({ title: document.title, text: message, url: this.urlValue });
      } catch {}
      return;
    }

    try {
      await navigator.clipboard.writeText(`${message} ${this.urlValue}`);
      this.flashShareLabel("Copied! Now paste it everywhere 📋");
    } catch {
      this.flashShareLabel("Couldn't copy, screenshot it! 📸");
    }
  }

  flashShareLabel(text) {
    const label = this.shareLabelTarget;
    label.dataset.original ||= label.textContent;
    label.textContent = text;
    clearTimeout(this.shareTimer);
    this.shareTimer = setTimeout(() => (label.textContent = label.dataset.original), 2500);
  }

  confetti() {
    if (this.reducedMotion) return;

    const colors = ["#E03647", "#F6C945", "#B1E7F6", "#90EE90", "#C4A1FF", "#FFB2EF", "#ffffff", "#000000"];
    const emojis = ["🥧", "💎", "🧀", "🥚", "✨"];
    const fragment = document.createDocumentFragment();

    for (let i = 0; i < 110; i++) {
      const piece = document.createElement("i");
      const emoji = i % 9 === 0;
      piece.className = emoji ? "confetti__piece confetti__piece--emoji" : "confetti__piece";
      if (emoji) piece.textContent = emojis[i % emojis.length];
      piece.style.setProperty("--x", `${Math.random() * 100}%`);
      piece.style.setProperty("--drift", `${(Math.random() - 0.5) * 160}px`);
      piece.style.setProperty("--spin", `${(Math.random() - 0.5) * 1440}deg`);
      piece.style.setProperty("--delay", `${Math.random() * 0.5}s`);
      piece.style.setProperty("--fall", `${2.2 + Math.random() * 1.8}s`);
      piece.style.setProperty("--color", colors[i % colors.length]);
      fragment.append(piece);
    }

    this.confettiTarget.replaceChildren(fragment);
    clearTimeout(this.confettiTimer);
    this.confettiTimer = setTimeout(() => this.confettiTarget.replaceChildren(), 5000);
  }
}
