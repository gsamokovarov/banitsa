# frozen_string_literal: true

class Wrapped
  KILOS_PER_EVENT = 3

  EGGS_PER_KILO = 3
  SIRENE_PER_KILO = 0.25
  SHEETS_PER_KILO = 9
  SHEET_LENGTH = 0.4
  KCAL_PER_KILO = 3_000

  PANDA_KILOS = 100
  LADA_KILOS = 1_150
  LYUTENITSA_JAR_KILOS = 0.26
  FOOTBALL_PITCH_METERS = 105
  KWH_PER_KCAL = 0.001163
  STUDENTSKI_GRAD_HEAT_KW = 30_000

  Persona = Data.define(:emoji, :name, :description)

  PERSONAS = [
    Persona.new("📐", "The Corner Piece Hunter", "You know the corners have the most crust. You have never, not once, taken a middle piece."),
    Persona.new("🥤", "The Boza Sommelier", "You can tell a Tuesday boza from a Thursday one. Notes of millet, regret and a hint of brown paper bag."),
    Persona.new("📜", "The Phyllo Philosopher", "Layers. Abstractions. Same thing, really. You explained both at 2 AM and nobody asked."),
    Persona.new("🧀", "The Sirene Maximalist", "There is no such thing as too much cheese. You have opened a GitHub issue about it."),
    Persona.new("⚡", "The Second Helping Speedrunner", "Any% banitsa. Personal best: 11 seconds from \"thanks to our sponsors\" to the tray."),
    Persona.new("🧻", "The Napkin Architect", "You drew the whole system design on a greasy napkin. It shipped. It is still in production."),
    Persona.new("🕊️", "The Last Piece Diplomat", "Nobody takes the last piece. Except you, after a polite, strategic 40 minute wait."),
    Persona.new("🫙", "The Lyutenitsa Heretic", "You put lyutenitsa on banitsa. We have talked about this. We still love you."),
    Persona.new("🎤", "The Q&A Questioner", "\"This is more of a comment than a question...\" – you, every meetup, mouth full of banitsa.")
  ].freeze

  Fortune = Data.define(:emoji, :text)

  FORTUNES = [
    Fortune.new("🔝", "Уволненията забрави, топ перформър ще си ти"),
    Fortune.new("💪", "На баници ще ти върви – най-големите ръки"),
    Fortune.new("🥔", "Късмет, любов... КАРТОФ"),
    Fortune.new("💎", "Endless методите научи, end-овете забрави"),
    Fortune.new("💲", "Харудерен уалет си вземи, криптото не го мисли"),
    Fortune.new("🚘", "С търпение се зареди, на сфетофар ще чакаш ти"),
    Fortune.new("💰", "Бизнеса ще ти върви, Shopify не ще те забрани"),
    Fortune.new("❤️", "Рубини подари, голяма любов ще те сполети"),
    Fortune.new("🙅‍♂️", "Тестовете си пиши, някой билд да не изплющи"),
    Fortune.new("🥬", "Баницата откажи, веган ще ставаш ти"),
    Fortune.new("💶", "Пари в евро ще броиш, за левчетата не ще тъжиш"),
    Fortune.new("💚", "Сърцето ще ти бие лудо – като зелен билд, същинско чудо"),
    Fortune.new("✈️", "Път ще хванеш, свят ще видиш – на Balkan Ruby ще се видим"),
    Fortune.new("📈", "Повишение ще получиш, нов framework не ще учиш"),
    Fortune.new("🤖", "Промптовете ти ще са кратки, а деплоите – винаги гладки"),
    Fortune.new("🔧", "Ruby 4 ще инсталираш, нито един gem не ще ремонтираш"),
    Fortune.new("🛌", "Здраве ще имаш за двама – и on-call смяна няма"),
    Fortune.new("🥧", "Баница ще хапваш често – на митъп, с приятели, честно"),
    Fortune.new("🪙", "Паричката е в твоето парче – богатство на всяко ъгълче"),
    Fortune.new("🔀", "Merge конфликти не ще имаш, с rebase-а ще се разбираш"),
    Fortune.new("🎤", "На сцената ще излезеш, с доклад всички ще разтресеш"),
    Fortune.new("🏖️", "Отпуска ще вземеш дълга, без лаптоп и без мъка"),
    Fortune.new("📚", "Документацията ще четеш, и пак нищо не ще разбереш"),
    Fortune.new("🏠", "Това парче е за къщата – върни го и си вземи друго")
  ].freeze

  ReceiptLine = Data.define(:label, :kilos)
  Streak = Data.define(:from, :to) do
    def days = (to - from).to_i
  end

  attr_reader :year

  def self.default_year(today = Date.current)
    today.month == 12 ? today.year : today.year - 1
  end

  def self.in_season?(today = Date.current) = today.month.in?([12, 1])

  def initialize(year = self.class.default_year)
    @year = year
  end

  def fortune_year = year + 1

  def events
    @events ||= Event .includes(talks: :speakers)
      .where.not(published_at: nil)
      .where(time: Date.new(year).all_year)
      .order(:time)
      .to_a
  end

  def events_count = events.size

  def vibe_events_count = events.count(&:vibe?)

  def ruby_events_count = events_count - vibe_events_count

  def events_per_month
    counts = events.group_by { it.time.month }.transform_values(&:size)
    (1..12).map { counts.fetch(it, 0) }
  end

  def carb_free_streak
    events
      .map { it.time.to_date }
      .each_cons(2)
      .map { |from, to| Streak.new(from, to) }
      .max_by(&:days)
  end

  def days_between_events
    return if events_count.zero?

    (Date.new(year).all_year.count / events_count.to_f).round
  end

  def all_time_events_count
    Event.where.not(published_at: nil).where(time: ..Date.new(year).end_of_year.end_of_day).count
  end

  def first_year = Event.minimum(:time)&.year || year

  def talks = events.flat_map(&:talks)

  def talks_count = talks.size

  def speakers_count = talks.flat_map(&:speakers).uniq.size

  def official_kilos = events_count * KILOS_PER_EVENT

  def receipt
    @receipt ||= begin
      lines = [
        ReceiptLine.new("Official banitsa (#{events_count} × #{KILOS_PER_EVENT} kg)", official_kilos),
        ReceiptLine.new("Second helpings", official_kilos * 0.5),
        ReceiptLine.new("\"Just a tiny piece\"", official_kilos * 0.4),
        ReceiptLine.new("Pieces \"for the road\"", official_kilos * 0.25),
        ReceiptLine.new("Crumbs in keyboards", events_count * 0.12)
      ]
      subtotal = lines.sum(&:kilos)
      lines << ReceiptLine.new("Euro rounding (sorry)", (subtotal * 0.1).ceil(1))
      lines.map { ReceiptLine.new(it.label, it.kilos.round(1)) }
    end
  end

  def total_kilos = receipt.sum(&:kilos).round(1)

  def inflation_percent
    return 0 if official_kilos.zero?

    ((total_kilos / official_kilos - 1) * 100).round
  end

  def pandas = (total_kilos / PANDA_KILOS).round(1)

  def ladas = (total_kilos / LADA_KILOS).round(2)

  def lyutenitsa_jars = (total_kilos / LYUTENITSA_JAR_KILOS).round

  def eggs = (total_kilos * EGGS_PER_KILO).round

  def sirene_kilos = (total_kilos * SIRENE_PER_KILO).round(1)

  def phyllo_sheets = (total_kilos * SHEETS_PER_KILO).round

  def phyllo_meters = (phyllo_sheets * SHEET_LENGTH).round

  def football_pitches = (phyllo_meters / FOOTBALL_PITCH_METERS.to_f).round(1)

  def kcal = (total_kilos * KCAL_PER_KILO).round

  def studentski_grad_heat_seconds = (kcal * KWH_PER_KCAL / STUDENTSKI_GRAD_HEAT_KW * 3600).round

  def persona = PERSONAS.sample

  def fortune = FORTUNES.sample
end
