module Webhooks
  class DisputesController < ApplicationController
    # Webhooks typically don't need CSRF protection, but we will add signature verification.
    protect_from_forgery with: :null_session, unless: -> { request.format.json? }

    before_action :verify_webhook_signature, only: [:create]

    # POST /webhooks/disputes
    def create
      payload = parse_payload
      errors = validate_payload(payload)

      if errors.any?
        render json: { errors: errors }, status: :bad_request
        return
      end

      event_key = build_event_key(payload)

      DisputeWebhookJob.perform_async(event_key, payload)

      render json: { status: "accepted" }, status: :accepted
    rescue JSON::ParserError
      render json: { errors: ["Invalid JSON body"] }, status: :bad_request
    end

    private

    def parse_payload
      if request.content_type&.include?("application/json")
        JSON.parse(request.raw_post)
      else
        params.to_unsafe_h
      end
    end

    REQUIRED_KEYS = %w[
      charge_external_id
      dispute_external_id
      amount_cents
      currency
      status
      event_type
      occurred_at
    ].freeze

    def validate_payload(payload)
      errors = []

      missing = REQUIRED_KEYS.reject { |key| payload.key?(key) }
      errors << "Missing keys: #{missing.join(', ')}" if missing.any?

      if payload["amount_cents"] && !integer_like?(payload["amount_cents"])
        errors << "amount_cents must be an integer"
      end

      if payload["occurred_at"]
        begin
          Time.iso8601(payload["occurred_at"].to_s)
        rescue ArgumentError
          errors << "occurred_at must be ISO8601 datetime"
        end
      end

      errors
    end

    def integer_like?(value)
      Integer(value)
      true
    rescue ArgumentError, TypeError
      false
    end

    def build_event_key(payload)
      [
        payload["dispute_external_id"],
        payload["event_type"],
        payload["occurred_at"]
      ].join(":")
    end

    def verify_webhook_signature
      secret = Rails.application.credentials.webhook_secret
      unless secret
        render json: { errors: ["Webhook secret not configured."] }, status: :internal_server_error
        return
      end

      # For simplicity, we'll use a basic shared secret in the header.
      # In a real-world scenario, you'd likely use HMAC-SHA256 signature verification.
      # Example: request.headers["X-Webhook-Signature"]
      unless request.headers["X-Webhook-Secret"] == secret
        render json: { errors: ["Invalid webhook signature."] }, status: :unauthorized
        return
      end
    end
  end
end

