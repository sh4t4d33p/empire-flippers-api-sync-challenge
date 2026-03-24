require "rails_helper"

RSpec.describe HubspotSync::DealsSyncService do
  let(:client) { instance_double(HubspotSync::Client) }
  let(:service) { described_class.new(client: client, close_days: 30) }

  describe "#call" do
    before do
      allow(client).to receive(:deal_exists?).and_return(false)
      allow(client).to receive(:search_deal_by_name).and_return(nil)
      allow(client).to receive(:create_deal).and_return({ "id" => "default-deal-id" })
      allow(client).to receive(:update_deal)
    end

    it "creates a deal when none exists and stores hubspot_deal_id" do
      listing = Listing.create!(
        listing_number: 1001,
        listing_price: 50_000,
        summary: "Great listing",
        listing_status: "For Sale"
      )

      allow(client).to receive(:create_deal).and_return({ "id" => "deal-1" })

      result = service.call

      expect(result).to include(created: 1, updated: 0, skipped: 0)
      expect(listing.reload.hubspot_deal_id).to eq("deal-1")
      expect(client).not_to have_received(:update_deal)
    end

    it "updates existing deal found by name and does not create duplicate" do
      listing = Listing.create!(
        listing_number: 1002,
        listing_price: 90_000,
        summary: "Second listing",
        listing_status: "For Sale"
      )

      allow(client).to receive(:search_deal_by_name).with("Listing 1002").and_return({ "id" => "deal-2" })

      result = service.call

      expect(result).to include(created: 0, updated: 1, skipped: 0)
      expect(client).not_to have_received(:create_deal)
      expect(listing.reload.hubspot_deal_id).to eq("deal-2")
    end

    it "uses stored hubspot_deal_id when it still exists" do
      listing = Listing.create!(
        listing_number: 1003,
        listing_price: 120_000,
        summary: "Third listing",
        listing_status: "For Sale",
        hubspot_deal_id: "deal-3"
      )

      allow(client).to receive(:deal_exists?).with("deal-3").and_return(true)

      result = service.call

      expect(result).to include(created: 0, updated: 1, skipped: 0)
      expect(client).not_to have_received(:search_deal_by_name)
      expect(client).not_to have_received(:create_deal)
      expect(listing.reload.hubspot_deal_id).to eq("deal-3")
    end

    it "processes only For Sale listings" do
      Listing.create!(
        listing_number: 1004,
        listing_price: 10_000,
        summary: "Sold listing",
        listing_status: "Sold"
      )
      Listing.create!(
        listing_number: 1005,
        listing_price: 20_000,
        summary: "For sale listing",
        listing_status: "For Sale"
      )

      allow(client).to receive(:create_deal).and_return({ "id" => "deal-5" })

      result = service.call

      expect(result).to include(created: 1, updated: 0, skipped: 0)
      expect(client).to have_received(:search_deal_by_name).once
    end
  end
end
