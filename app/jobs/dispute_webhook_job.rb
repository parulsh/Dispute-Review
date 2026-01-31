class DisputeWebhookJob
  include Sidekiq::Job

  # event_key: idempotency key
  # payload: raw webhook payload as a hash
  def perform(event_key, payload)
    occurred_at = Time.iso8601(payload["occurred_at"].to_s)

    webhook_event = WebhookEvent.find_or_initialize_by(event_key:)

    # Idempotency: if we've already processed this event, do nothing.
    return if webhook_event.processed_at.present?

    ActiveRecord::Base.transaction do
      webhook_event.dispute_external_id ||= payload["dispute_external_id"]
      webhook_event.event_type ||= payload["event_type"]
      webhook_event.occurred_at ||= occurred_at
      webhook_event.raw_payload = payload

      charge = upsert_charge!(payload)
      dispute = upsert_dispute!(payload, charge)

      apply_event_to_dispute!(dispute, payload, occurred_at)

      webhook_event.processed_at = Time.current
      webhook_event.save!
    end
  end

  private

  def upsert_charge!(payload)
    charge = Charge.find_or_initialize_by(external_id: payload["charge_external_id"])
    charge.amount_cents ||= payload["amount_cents"].to_i
    charge.currency ||= payload["currency"] || "USD"
    charge.save! if charge.changed?
    charge
  end

  def upsert_dispute!(payload, charge)
    dispute = Dispute.find_or_initialize_by(external_id: payload["dispute_external_id"])
    dispute.charge ||= charge
    dispute.amount_cents = payload["amount_cents"].to_i if payload["amount_cents"]
    dispute.currency = payload["currency"] if payload["currency"]
    dispute.external_payload = payload
    dispute.save! if dispute.new_record? || dispute.changed?
    puts "dispute: #{dispute.inspect}"
    dispute
  end

  def apply_event_to_dispute!(dispute, payload, occurred_at)
    event_type = payload["event_type"]

    case event_type
    when "dispute.opened"
      apply_status_update!(dispute, "open", payload, occurred_at)
    when "dispute.updated"
      if payload["status"].present? && Dispute::STATUSES.include?(payload["status"].to_s)
        apply_status_update!(dispute, payload["status"].to_s, payload, occurred_at)
      end
    when "dispute.closed"
      outcome = (payload["status"] || payload["outcome"]).to_s
      mapped = outcome == "won" ? "won" : outcome == "lost" ? "lost" : nil
      apply_status_update!(dispute, mapped, payload, occurred_at) if mapped
    else
      # Unknown event types are ignored but payload is still saved on the dispute
    end
  end

  # Apply a status update if the event is not out-of-order relative to existing timestamps.
  def apply_status_update!(dispute, new_status, payload, occurred_at)
    return unless new_status

    # Out-of-order handling: ignore if we already have a more recent status event
    if dispute.status_occurred_at && occurred_at < dispute.status_occurred_at
      return
    end

    previous_status = dispute.status

    dispute.status = new_status
    dispute.status_occurred_at = occurred_at
    dispute.opened_at = [dispute.opened_at, occurred_at].compact.min if new_status == "open" || dispute.opened_at.present?
    dispute.opened_at ||= occurred_at if dispute.opened_at.nil? && new_status == "open"

    if %w[won lost].include?(new_status)
      dispute.closed_at = occurred_at if dispute.closed_at.nil? || occurred_at >= dispute.closed_at
    else
      # If a non-final status comes after a final one (reopen-like behavior), clear closed_at
      dispute.closed_at = nil if dispute.closed_at && occurred_at >= dispute.closed_at
    end

    dispute.external_payload = payload
    dispute.save!

    dispute.case_actions.create!(
      actor: nil,
      action: "webhook_event",
      note: nil,
      details: {
        event_type: payload["event_type"],
        from: previous_status,
        to: new_status,
        occurred_at: occurred_at,
        external: {
          status: payload["status"],
          amount_cents: payload["amount_cents"],
          currency: payload["currency"]
        }
      }
    )
  end
end
