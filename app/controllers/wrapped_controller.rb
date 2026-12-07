# frozen_string_literal: true

class WrappedController < ApplicationController
  layout "wrapped"

  def show
    @wrapped = Wrapped.new
    @fortune = @wrapped.fortune
  end
end
