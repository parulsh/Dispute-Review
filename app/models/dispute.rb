class Dispute < ApplicationRecord
  include AASM

  STATUSES = %w[open needs_evidence awaiting_decision won lost].freeze

  belongs_to :charge
  has_many :case_actions, dependent: :destroy
  has_many :evidence, dependent: :destroy
  has_one :adjustment, dependent: :destroy

  validates :external_id, presence: true, uniqueness: true
  validates :status, presence: true, inclusion: { in: STATUSES }

  STATUS_TO_EVENT = {
    "open" => :reopen,
    "needs_evidence" => :move_to_needs_evidence,
    "awaiting_decision" => :move_to_awaiting_decision,
    "won" => :move_to_won,
    "lost" => :move_to_lost
  }.freeze

  # State graph (simplified):
  #   open -> needs_evidence -> awaiting_decision -> won/lost
  #   open -> awaiting_decision
  #   open -> won/lost
  #   needs_evidence -> open
  #   awaiting_decision -> open
  #   won/lost -> open (reopen)
  #
  # Admin/manual flows use Dispute#transition_to!(status),
  # which maps to these AASM events via STATUS_TO_EVENT.
  # Webhook flows also ultimately rely on the same API, so
  # all state changes go through a single, auditable path.
  aasm column: :status, whiny_transitions: false do
    state :open, initial: true
    state :needs_evidence
    state :awaiting_decision
    state :won
    state :lost

    event :move_to_needs_evidence do
      transitions from: :open, to: :needs_evidence
    end

    event :move_to_awaiting_decision do
      transitions from: :open, to: :awaiting_decision
      transitions from: :needs_evidence, to: :awaiting_decision
    end

    event :move_to_won do
      transitions from: :open, to: :won
      transitions from: :awaiting_decision, to: :won
    end

    event :move_to_lost do
      transitions from: :open, to: :lost
      transitions from: :awaiting_decision, to: :lost
    end

    event :reopen do
      transitions from: :needs_evidence, to: :open
      transitions from: :awaiting_decision, to: :open
      transitions from: :won, to: :open
      transitions from: :lost, to: :open
    end
  end

  def open?
    status == "open"
  end

  def needs_evidence?
    status == "needs_evidence"
  end

  def awaiting_decision?
    status == "awaiting_decision"
  end

  def won?
    status == "won"
  end

  def lost?
    status == "lost"
  end

  # Transition the dispute to a new status, recording an audit CaseAction.
  # actor: User performing the change (can be nil for system/webhook)
  # note: optional note (required by callers for sensitive transitions like reopen)
  # details: extra JSON metadata (e.g., source: "manual" or "webhook")
  def transition_to!(new_status, actor:, note: nil, details: {})
    new_status = new_status.to_s
    raise ArgumentError, "invalid status #{new_status}" unless STATUSES.include?(new_status)
    raise ArgumentError, "transition to same status" if new_status == status
    raise ArgumentError, "transition #{status} -> #{new_status} not allowed" unless allowed_transition?(new_status)

    event_name = STATUS_TO_EVENT[new_status]
    raise ArgumentError, "no event mapped for status #{new_status}" unless event_name
    raise ArgumentError, "transition #{status} -> #{new_status} not allowed" unless aasm.may_fire_event?(event_name)

    now = Time.current

    Dispute.transaction do
      previous_status = status

      aasm.fire!(event_name)
      self.status_occurred_at = now

      self.opened_at ||= now if new_status == "open"

      if %w[won lost].include?(new_status)
        self.closed_at ||= now
      elsif %w[open needs_evidence awaiting_decision].include?(new_status)
        self.closed_at = nil if closed_at.present?
      end

      save!

      case_actions.create!(
        actor: actor,
        action: "state_transition",
        note: note,
        details: {
          from: previous_status,
          to: new_status,
          metadata: details
        }
      )
    end
  end

  # Basic allowed transitions; RBAC will further constrain by role in controllers.
  def allowed_transition?(new_status)
    event_name = STATUS_TO_EVENT[new_status.to_s]
    return false unless event_name

    aasm.may_fire_event?(event_name)
  end
end

