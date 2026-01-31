module Reports
  class DailyDisputeVolume
    include DateParsing

    attr_reader :from_date, :to_date, :rows

    def initialize(user:, params:)
      @user = user
      @params = params

      build!
    end

    private

    attr_reader :user, :params

    def time_zone
      user&.time_zone || "UTC"
    end

    def build!
      Time.use_zone(time_zone) do
        @from_date = parse_date(params[:from]) || 14.days.ago.to_date
        @to_date = parse_date(params[:to]) || Time.zone.today

        from_utc = @from_date.beginning_of_day.utc
        to_utc = @to_date.end_of_day.utc

        # Use SQL aggregation to optimize the query
        @rows = Dispute.where(opened_at: from_utc..to_utc)
                       .group("DATE(opened_at AT TIME ZONE 'UTC' AT TIME ZONE '#{time_zone}')")
                       .select("DATE(opened_at AT TIME ZONE 'UTC' AT TIME ZONE '#{time_zone}') AS date, COUNT(*) AS count, SUM(amount_cents) AS amount_cents")
                       .order("date ASC")
                       .map do |record|
          {
            date: record.date.to_date,
            count: record.count,
            amount_cents: record.amount_cents || 0
          }
        end
      end
    end

  end
end

