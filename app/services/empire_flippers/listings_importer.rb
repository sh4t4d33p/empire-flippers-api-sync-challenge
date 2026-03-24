module EmpireFlippers
  class ListingsImporter
    DEFAULT_LIMIT = 100
    DEFAULT_SLEEP_INTERVAL_SECONDS = 1.0

    def initialize(client: Client.new, limit: DEFAULT_LIMIT, sleep_interval: DEFAULT_SLEEP_INTERVAL_SECONDS, logger: Rails.logger)
      @client = client
      @limit = limit
      @sleep_interval = sleep_interval
      @logger = logger
    end

    def call
      page = 1
      imported_count = 0

      loop do
        response = @client.fetch_listings(page: page, limit: @limit)
        listings = response.fetch(:listings, [])

        break if listings.empty?

        imported_count += upsert_listings(listings)
        last_page = response[:last_page]
        break if last_page && page >= last_page

        page += 1
        sleep(@sleep_interval) if @sleep_interval.positive?
      end

      @logger.info("EmpireFlippers::ListingsImporter completed: #{imported_count} listings imported or updated")
      imported_count
    end

    private

    def upsert_listings(listings)
      now = Time.current
      records = listings.filter_map { |listing| build_record(listing, now) }

      return 0 if records.empty?

      Listing.upsert_all(
        records,
        unique_by: :index_listings_on_listing_number,
        update_only: %i[listing_price summary listing_status source_id source_payload updated_at],
        record_timestamps: false
      )

      records.size
    end

    def build_record(listing, now)
      listing_number = listing["listing_number"]
      return nil if listing_number.blank?

      {
        listing_number: listing_number.to_i,
        listing_price: listing["listing_price"],
        summary: listing["summary"],
        listing_status: listing["listing_status"],
        source_id: listing["id"],
        source_payload: listing,
        created_at: now,
        updated_at: now
      }
    end
  end
end
