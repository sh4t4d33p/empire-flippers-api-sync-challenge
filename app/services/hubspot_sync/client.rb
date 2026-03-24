require "json"

module HubspotSync
  class Client
    class RequestError < StandardError; end

    DEALS_PATH = "/crm/v3/objects/deals".freeze
    DEALS_SEARCH_PATH = "/crm/v3/objects/deals/search".freeze

    def initialize(access_token: ENV["HUBSPOT_ACCESS_TOKEN"].presence, connection: nil)
      raise RequestError, "Missing HubSpot credentials. Set HUBSPOT_ACCESS_TOKEN." if access_token.blank?

      @connection = connection || Hubspot::Client.new(access_token: access_token)
    end

    def deal_exists?(deal_id)
      get_deal(deal_id)
      true
    rescue RequestError
      false
    end

    def get_deal(deal_id)
      request(
        method: "GET",
        path: "#{DEALS_PATH}/#{deal_id}"
      )
    end

    def search_deal_by_name(deal_name)
      response = request(
        method: "POST",
        path: DEALS_SEARCH_PATH,
        body: {
          filterGroups: [
            {
              filters: [
                {
                  propertyName: "dealname",
                  operator: "EQ",
                  value: deal_name
                }
              ]
            }
          ],
          properties: %w[dealname amount closedate description],
          limit: 1
        }
      )

      response.fetch("results", []).first
    end

    def create_deal(properties)
      request(
        method: "POST",
        path: DEALS_PATH,
        body: { properties: properties }
      )
    end

    def update_deal(deal_id, properties)
      request(
        method: "PATCH",
        path: "#{DEALS_PATH}/#{deal_id}",
        body: { properties: properties }
      )
    end

    private

    def request(method:, path:, body: nil)
      response = @connection.api_request(
        method: method,
        path: path,
        body: body,
        default_json: true
      )

      status = extract_status(response)
      parsed = parse_json(response&.body)
      return parsed if status.between?(200, 299)

      raise RequestError, "HubSpot request failed (#{status}): #{parsed}"
    rescue StandardError => e
      raise e if e.is_a?(RequestError)

      raise RequestError, "HubSpot request failed: #{e.class} - #{e.message}"
    end

    def parse_json(payload)
      return {} if payload.blank?

      JSON.parse(payload)
    rescue JSON::ParserError
      {}
    end

    def extract_status(response)
      return response.status.to_i if response.respond_to?(:status)
      return response.code.to_i if response.respond_to?(:code)

      0
    end
  end
end
