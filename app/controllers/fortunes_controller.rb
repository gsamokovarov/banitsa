# frozen_string_literal: true

class FortunesController < ApplicationController
  layout "fortunes"

  def show
    @wrapped = BanitsaWrapped.new
    @fortune = Fortune.pick
  end
end
