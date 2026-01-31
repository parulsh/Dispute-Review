module ApplicationHelper
  def format_money(amount_cents, currency = "USD")
    "%s%.2f" % [money_currency_symbol(currency), amount_cents / 100.0]
  end

  def display_time_in_zone(time_object)
    return "N/A" unless time_object

    # Use current_user.time_zone if available, otherwise default to UTC
    user_time_zone = current_user&.time_zone || "UTC"

    Time.use_zone(user_time_zone) do
      time_object.in_time_zone.strftime("%Y-%m-%d %H:%M %Z")
    end
  end

  private

  def money_currency_symbol(currency)
    case currency.to_s.upcase
    when "USD"
      "$"
    when "EUR"
      "€"
    when "GBP"
      "£"
    else
      ""
    end
  end
end
