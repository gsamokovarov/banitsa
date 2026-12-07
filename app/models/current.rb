# frozen_string_literal: true

class Current < ActiveSupport::CurrentAttributes
  attribute :vibe

  def vibe? = !!vibe
end
