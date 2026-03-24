require "json"

module EmpireFlippers
  class Client
    class RequestError < StandardError; end

    DEFAULT_BASE_URL = "https://api.empireflippers.com".freeze
    DEFAULT_LISTINGS_PATH = "/api/v1/listings/list".freeze
    DEFAULT_LIMIT = 100

    def initialize(base_url: ENV.fetch("EMPIRE_FLIPPERS_BASE_URL", DEFAULT_BASE_URL), listings_path: ENV.fetch("EMPIRE_FLIPPERS_LISTINGS_PATH", DEFAULT_LISTINGS_PATH), connection: nil)
      @listings_path = listings_path
      @connection = connection || Faraday.new(url: base_url)
    end

    def fetch_listings(page:, limit: DEFAULT_LIMIT)
      response = @connection.get(@listings_path) do |req|
        req.params["page"] = page
        req.params["limit"] = limit
      end

      raise RequestError, "Empire Flippers API request failed with status #{response.status}" unless response.success?

      parsed_body = parse_json(response.body)
      listings = extract_listings(parsed_body)

      {
        listings: listings,
        last_page: extract_last_page(parsed_body)
      }
    end

    private

    def parse_json(payload)
      JSON.parse(payload)
    rescue JSON::ParserError => e
      raise RequestError, "Empire Flippers API returned invalid JSON: #{e.message}"
    end

    def extract_listings(parsed_body)
      return [] unless parsed_body.is_a?(Hash)

      listings =
        parsed_body.dig("data", "listings") ||
        parsed_body.dig("data", "data") ||
        parsed_body["listings"] ||
        []

      listings.is_a?(Array) ? listings : []
    end

    def extract_last_page(parsed_body)
      return nil unless parsed_body.is_a?(Hash)

      candidate =
        parsed_body.dig("data", "last_page") ||
        parsed_body.dig("data", "total_pages") ||
        parsed_body.dig("meta", "last_page") ||
        parsed_body.dig("meta", "total_pages") ||
        parsed_body.dig("pagination", "last_page") ||
        parsed_body.dig("pagination", "total_pages") ||
        parsed_body["last_page"]

      candidate.to_i if candidate
    end
  end
end
