require "test_helper"

class EventsControllerTest < ActionDispatch::IntegrationTest
  test "GET /events.ics includes published events across years and excludes drafts" do
    events = [
      create(:event, :random, :published, time: 1.year.ago, published_at: 1.year.ago),
      create(:event, :random, :published, time: 1.week.from_now),
      create(:event, :random, :published, time: 1.year.from_now)
    ]
    create :event, :random, time: 2.weeks.from_now

    get events_path(format: :ics)

    assert_response :success
    assert_equal "text/calendar", response.media_type
    calendars = Icalendar::Calendar.parse(response.body)
    assert_equal 1, calendars.size
    assert_equal(events.map { Link.event_url(_1) }, calendars.first.events.map { _1.uid.to_s })
    assert_equal(events.map { Link.event_url(_1) }, calendars.first.events.map { _1.url.to_s })
  end

  test "GET /events.ics returns an empty calendar when no events are published" do
    create :event, :random

    get events_path(format: :ics)

    assert_response :success
    calendars = Icalendar::Calendar.parse(response.body)
    assert_equal 1, calendars.size
    assert_empty calendars.first.events
  end

  test "GET /events/:id.ics still returns a single event" do
    event = create :event, :random, :published

    get event_path(event, format: :ics)

    assert_response :success
    assert_equal "text/calendar", response.media_type
    calendar = Icalendar::Calendar.parse(response.body).sole
    assert_equal Link.event_url(event), calendar.events.sole.url.to_s
    assert_equal EventDetails.new(event).calendar_title, calendar.events.sole.summary.to_s
  end

  test "GET /events/:id falls back to the Ruby Banitsa OGP banner" do
    event = create :event, :random, :published

    get event_path(event)

    assert_select "meta[property='og:image'][content*='/banner']"
    assert_select "meta[name='twitter:image'][content*='/banner']"
  end

  test "GET /events/:id falls back to the Vibe Banitsa OGP banner for vibe events" do
    event = create :event, :random, :published, :vibe

    get event_path(event)

    assert_select "meta[property='og:image'][content*='/vibe_banner']"
  end

  test "GET /events/:id renders an X large image card with a canonical URL" do
    event = create :event, :random, :published

    get event_path(event)

    assert_select "meta[name='twitter:card'][content='summary_large_image']"
    assert_select "meta[property='og:url'][content$='/events/#{event.id}']"
    assert_select "meta[property='og:title']", count: 1
    assert_select "meta[name='twitter:title']", count: 1
  end

  test "GET /events/:id shows the event photos in a gallery" do
    event = create :event, :random, :published
    2.times do |i|
      event.photos.attach io: file_fixture("koleltse.png").open, filename: "photo-#{i}.png"
    end

    get event_path(event)

    assert_response :success
    gallery = css_select("[data-controller=gallery]").sole
    urls = JSON.parse(gallery["data-gallery-urls-value"])
    assert_equal(%w[photo-0.png photo-1.png], urls.map { File.basename(_1) })
    assert(urls.all? { _1.include?("/representations/") })
    assert_select gallery, "img[data-gallery-target=print]", count: 2
    assert_select gallery, "dialog"
    assert_select gallery, "button[data-action='gallery#next']", count: 2
  end

  test "GET /events/:id has no gallery navigation for a single photo" do
    event = create :event, :random, :published
    event.photos.attach io: file_fixture("koleltse.png").open, filename: "photo.png"

    get event_path(event)

    assert_select "[data-controller=gallery]", count: 1
    assert_select "img[data-gallery-target=print]", count: 1
    assert_select "button[data-action='gallery#next']", count: 0
  end

  test "GET /events/:id has no gallery without photos" do
    event = create :event, :random, :published

    get event_path(event)

    assert_select "[data-controller=gallery]", count: 0
  end
end
