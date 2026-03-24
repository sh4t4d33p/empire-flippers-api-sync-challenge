module HubspotSync
  class DealsSyncService
    def initialize(client: Client.new, relation: Listing.for_sale, close_days: ENV.fetch("HUBSPOT_DEAL_CLOSE_DAYS", 30).to_i, logger: Rails.logger)
      @client = client
      @relation = relation
      @close_days = close_days
      @logger = logger
    end

    def call
      result = { created: 0, updated: 0, skipped: 0 }

      @relation.find_each do |listing|
        properties = build_properties(listing)
        deal_id = resolve_existing_deal_id(listing, properties["dealname"])

        if deal_id.present?
          @client.update_deal(deal_id, properties)
          persist_deal_reference(listing, deal_id)
          result[:updated] += 1
        else
          response = @client.create_deal(properties)
          created_id = response.fetch("id")
          persist_deal_reference(listing, created_id)
          result[:created] += 1
        end
      rescue StandardError => e
        result[:skipped] += 1
        @logger.error("HubspotSync::DealsSyncService failed for listing #{listing.id}: #{e.class} - #{e.message}")
      end

      @logger.info("HubspotSync::DealsSyncService completed: #{result}")
      result
    end

    private

    def resolve_existing_deal_id(listing, deal_name)
      return listing.hubspot_deal_id if listing.hubspot_deal_id.present? && @client.deal_exists?(listing.hubspot_deal_id)

      existing_deal = @client.search_deal_by_name(deal_name)
      existing_deal&.fetch("id", nil)
    end

    def persist_deal_reference(listing, deal_id)
      listing.update!(hubspot_deal_id: deal_id)
    end

    def build_properties(listing)
      {
        "dealname" => "Listing #{listing.listing_number}",
        "amount" => listing.listing_price.to_s,
        "closedate" => close_date_epoch_ms,
        "description" => listing.summary.to_s
      }
    end

    def close_date_epoch_ms
      (@close_days.days.from_now.end_of_day.to_f * 1000).to_i.to_s
    end
  end
end
