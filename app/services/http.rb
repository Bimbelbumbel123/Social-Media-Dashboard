# Small Faraday factory used by all platform integrations.
# Tests can set Http.test_stubs to a Faraday::Adapter::Test::Stubs instance
# so no real network request is made.
module Http
  class Error < StandardError; end

  mattr_accessor :test_stubs

  def self.connection(url, headers: {})
    Faraday.new(url: url, headers: headers) do |f|
      f.request :url_encoded
      # Outer middleware first: the inner :json parses error bodies before
      # :raise_error turns them into exceptions.
      f.response :raise_error
      f.response :json, content_type: /\bjson/
      f.options.timeout = 15
      f.options.open_timeout = 5
      test_stubs ? f.adapter(:test, test_stubs) : f.adapter(Faraday.default_adapter)
    end
  end

  # Turns Faraday errors into a readable message for the dashboard.
  def self.with_errors(platform)
    yield
  rescue Faraday::Error => e
    body = e.response&.dig(:body)
    detail = extract_message(body) || e.message
    raise Error, "#{platform}: #{detail}"
  end

  def self.extract_message(body)
    return body.to_s.truncate(200) unless body.is_a?(Hash)

    error = body["error"]
    candidates = [
      error.is_a?(Hash) ? (error["message"] || error["error_user_msg"]) : error,
      body["error_description"],
      body["message"]
    ]
    candidates.compact_blank.first&.to_s&.truncate(200)
  end
end
