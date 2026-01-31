module Admin
  class ReportsController < ApplicationController
    before_action :require_login
    before_action -> { require_role(:admin, :reviewer, :read_only) }

    def daily_dispute_volume
      report = ::Reports::DailyDisputeVolume.new(user: current_user, params:)
      @from_date = report.from_date
      @to_date = report.to_date
      @rows = report.rows

      respond_to do |format|
        format.html
        format.json do
          render json: {
            from: @from_date,
            to: @to_date,
            rows: @rows
          }
        end
      end
    end

    def time_to_decision
      report = ::Reports::TimeToDecision.new(user: current_user, params:)
      @from_date = report.from_date
      @to_date = report.to_date
      @rows = report.rows

      respond_to do |format|
        format.html
        format.json do
          render json: {
            from: @from_date,
            to: @to_date,
            rows: @rows
          }
        end
      end
    end
  end
end

