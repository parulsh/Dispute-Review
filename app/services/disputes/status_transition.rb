module Disputes
  class StatusTransition < ApplicationService
    def initialize(dispute:, actor:, new_status:, note: nil, metadata: {})
      @dispute = dispute
      @actor = actor
      @new_status = new_status
      @note = note
      @metadata = metadata
    end

    def call
      dispute.transition_to!(new_status, actor: actor, note: note, details: metadata)
      Result.new(success?: true, value: dispute)
    rescue StandardError => e
      Result.new(success?: false, error: e)
    end

    private

    attr_reader :dispute, :actor, :new_status, :note, :metadata
  end
end

