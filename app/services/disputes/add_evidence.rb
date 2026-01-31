module Disputes
  class AddEvidence < ApplicationService
    def initialize(dispute:, kind:, note:, file_path: nil)
      @dispute = dispute
      @kind = kind
      @note = note
      @file_path = file_path
    end

    def call
      evidence = dispute.evidence.create!(kind: kind, metadata: build_metadata)
      Result.new(success?: true, value: evidence)
    rescue StandardError => e
      Result.new(success?: false, error: e)
    end

    private

    attr_reader :dispute, :kind, :note, :file_path

    def build_metadata
      metadata = { note: note }
      return metadata if file_path.blank?

      metadata[:file_path] = file_path
      metadata[:original_filename] = File.basename(file_path)
      metadata
    end
  end
end

