class Rack::Attack
  # Throttle login attempts by IP (e.g., 5 reqs / 20 seconds)
  throttle("logins/ip", limit: 5, period: 20.seconds) do |req|
    if req.path == "/login" && req.post?
      req.ip
    end
  end

  # Throttle webhook posts by IP (e.g., 60 reqs / minute)
  throttle("webhooks/disputes/ip", limit: 60, period: 1.minute) do |req|
    if req.path == "/webhooks/disputes" && req.post?
      req.ip
    end
  end

  # You can customize responses here if desired
  self.throttled_responder = lambda do |_env|
    [429, { "Content-Type" => "application/json" }, [{ error: "Rate limit exceeded" }.to_json]]
  end
end

