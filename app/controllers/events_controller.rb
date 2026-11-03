# frozen_string_literal: true

class EventsController < ApplicationController
  def show
    @event = Event.find(params[:id])
    ::Current.vibe = @event.vibe?

    respond_to do |format|
      format.html
      format.ics do
        send_data EventCalendar.for(@event), type: "text/calendar", disposition: "attachment"
      end
    end
  end

  def index
    respond_to do |format|
      format.html do
        @pagination = EventPagination.new params.fetch(:year, Date.current.year).to_i
        @events =
          Event.includes(:venue, talks: :speakers)
               .during(Date.new(@pagination.year))
               .where("time < ?", Date.current)
               .order(time: :desc)
      end
      format.ics do
        events = Event.where.not(published_at: nil).includes(talks: :speakers).order(time: :asc)
        send_data EventCalendar.for(events), type: "text/calendar", disposition: "attachment"
      end
    end
  end
end
