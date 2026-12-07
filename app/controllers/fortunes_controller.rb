# frozen_string_literal: true

class FortunesController < ApplicationController
  layout "fortunes"

  def show
    @wrapped = Wrapped.new
    @fortune = @wrapped.fortune
  end
end
