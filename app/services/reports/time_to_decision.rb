module Reports
  class TimeToDecision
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
        @from_date = parse_date(params[:from]) || 30.days.ago.to_date
        @to_date = parse_date(params[:to]) || Time.zone.today

        from_utc = @from_date.beginning_of_day.utc
        to_utc = @to_date.end_of_day.utc

        scope = Dispute.where(status: %w[won lost])
                       .where.not(opened_at: nil, closed_at: nil)
                       .where(closed_at: from_utc..to_utc)
                       .select(:id, :opened_at, :closed_at)

        by_week = Hash.new { |h, k| h[k] = [] }

        scope.find_each do |dispute|
          duration_seconds = (dispute.closed_at - dispute.opened_at).to_f
          next if duration_seconds.negative?

          local_closed = dispute.closed_at.in_time_zone(time_zone)
          week_start = local_closed.to_date.beginning_of_week(:monday)
          by_week[week_start] << duration_seconds
        end

        @rows = by_week.sort_by { |week_start, _| week_start }.map do |week_start, durations|
          sorted = durations.sort
          {
            week_start: week_start,
            count: durations.size,
            p50_hours: percentile(sorted, 0.50) / 3600.0,
            p90_hours: percentile(sorted, 0.90) / 3600.0
          }
        end
      end
    end

    def percentile(sorted_seconds, fraction)
      return 0.0 if sorted_seconds.empty?

      index = ((sorted_seconds.length - 1) * fraction).round
      sorted_seconds[index].to_f
    end
  end
end

