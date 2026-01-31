module Admin
  class DisputesController < ApplicationController
    before_action :require_login
    before_action -> { require_role(:admin, :reviewer, :read_only) }, only: [:index, :show]
    before_action -> { require_role(:admin, :reviewer) }, only: [:update_status, :add_evidence]
    before_action :set_dispute, only: [:show, :update_status, :add_evidence]
    before_action :build_evidence, only: [:show]

    def index
      @disputes = Dispute.includes(:charge).order(opened_at: :desc)
      @disputes = @disputes.where(status: params[:status]) if params[:status].present?
      @disputes = @disputes.page(params[:page]).per(20)
    end

    def show
      @case_actions = @dispute.case_actions.includes(:actor).order(created_at: :desc)
      @evidence = @dispute.evidence.order(created_at: :desc)
    end

    # TODO: Implement update_status and add_evidence actions in a later step

    def update_status
      attrs = dispute_status_params
      new_status = attrs[:status]
      note = attrs[:note]

      result = Disputes::StatusTransition.call(
        dispute: @dispute,
        actor: current_user,
        new_status:,
        note:,
        metadata: { source: "admin_ui" }
      )

      if result.success?
        redirect_to admin_dispute_path(@dispute), notice: "Dispute status updated to #{new_status.titleize}."
      else
        message =
          case result.error
          when ActiveRecord::RecordInvalid
            result.error.record.errors.full_messages.join(", ")
          else
            result.error.message
          end
        redirect_to admin_dispute_path(@dispute), alert: "Failed to update status: #{message}"
      end
    end

    def add_evidence
      attrs = evidence_params
      kind = attrs[:kind]
      note = attrs[:note]
      file_path = attrs[:file_path]

      result = Disputes::AddEvidence.call(
        dispute: @dispute,
        kind:,
        note:,
        file_path:
      )

      if result.success?
        redirect_to admin_dispute_path(@dispute), notice: "Evidence added successfully."
      else
        message =
          case result.error
          when ActiveRecord::RecordInvalid
            result.error.record.errors.full_messages.join(", ")
          else
            result.error.message
          end
        redirect_to admin_dispute_path(@dispute), alert: "Failed to add evidence: #{message}"
      end
    end

    private

    def set_dispute
      @dispute = Dispute.find(params[:id])
    end

    def build_evidence
      @evidence = @dispute.evidence.build
    end

    def dispute_status_params
      params.require(:dispute).permit(:status, :note)
    end

    def evidence_params
      params.require(:evidence).permit(:kind, :note, :file_path)
    end
  end
end