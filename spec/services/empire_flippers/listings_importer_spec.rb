require "rails_helper"

RSpec.describe EmpireFlippers::ListingsImporter do
  let(:client) { instance_double(EmpireFlippers::Client) }
  let(:importer) { described_class.new(client: client, sleep_interval: 0) }

  describe "#call" do
    it "imports listings and is idempotent across runs" do
      payload = {
        "id" => "uuid-1",
        "listing_number" => 1234,
        "listing_price" => "50000",
        "summary" => "First summary",
        "listing_status" => "For Sale"
      }

      allow(client).to receive(:fetch_listings).with(page: 1, limit: 100)
                                          .and_return({ listings: [payload], last_page: 1 })

      expect { importer.call }.to change(Listing, :count).from(0).to(1)
      expect { importer.call }.not_to change(Listing, :count)
      expect(Listing.find_by!(listing_number: 1234).summary).to eq("First summary")
    end

    it "updates existing listing when payload changes" do
      initial_payload = {
        "id" => "uuid-2",
        "listing_number" => 5678,
        "listing_price" => "120000",
        "summary" => "Original",
        "listing_status" => "For Sale"
      }
      updated_payload = initial_payload.merge(
        "summary" => "Updated summary",
        "listing_status" => "Sold"
      )

      allow(client).to receive(:fetch_listings).with(page: 1, limit: 100)
                                          .and_return({ listings: [initial_payload], last_page: 1 })
      importer.call

      allow(client).to receive(:fetch_listings).with(page: 1, limit: 100)
                                          .and_return({ listings: [updated_payload], last_page: 1 })

      expect { importer.call }.not_to change(Listing, :count)
      listing = Listing.find_by!(listing_number: 5678)
      expect(listing.summary).to eq("Updated summary")
      expect(listing.listing_status).to eq("Sold")
    end

    it "handles paginated API responses" do
      page_1_payload = {
        "id" => "uuid-3",
        "listing_number" => 1001,
        "listing_price" => "1000",
        "summary" => "Page one",
        "listing_status" => "For Sale"
      }
      page_2_payload = {
        "id" => "uuid-4",
        "listing_number" => 1002,
        "listing_price" => "2000",
        "summary" => "Page two",
        "listing_status" => "For Sale"
      }

      allow(client).to receive(:fetch_listings).with(page: 1, limit: 100)
                                          .and_return({ listings: [page_1_payload], last_page: 2 })
      allow(client).to receive(:fetch_listings).with(page: 2, limit: 100)
                                          .and_return({ listings: [page_2_payload], last_page: 2 })

      expect { importer.call }.to change(Listing, :count).from(0).to(2)
    end

    it "skips invalid listing payloads with missing listing_number" do
      payload = {
        "id" => "uuid-5",
        "listing_price" => "10000",
        "summary" => "Missing listing number",
        "listing_status" => "For Sale"
      }

      allow(client).to receive(:fetch_listings).with(page: 1, limit: 100)
                                          .and_return({ listings: [payload], last_page: 1 })

      expect { importer.call }.not_to change(Listing, :count)
    end
  end
end
