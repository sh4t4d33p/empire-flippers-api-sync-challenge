require 'rails_helper'

RSpec.describe Listing, type: :model do
  describe "validations" do
    it "is invalid without listing_number" do
      listing = described_class.new(listing_number: nil)

      expect(listing).not_to be_valid
      expect(listing.errors[:listing_number]).to include("can't be blank")
    end

    it "enforces unique listing_number" do
      described_class.create!(listing_number: 1001)
      duplicate = described_class.new(listing_number: 1001)

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:listing_number]).to include("has already been taken")
    end

    it "enforces unique hubspot_deal_id when present" do
      described_class.create!(listing_number: 1002, hubspot_deal_id: "deal-1")
      duplicate = described_class.new(listing_number: 1003, hubspot_deal_id: "deal-1")

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:hubspot_deal_id]).to include("has already been taken")
    end
  end

  describe ".for_sale" do
    it "returns only for sale listings" do
      for_sale = described_class.create!(listing_number: 2001, listing_status: "For Sale")
      described_class.create!(listing_number: 2002, listing_status: "Sold")

      expect(described_class.for_sale).to contain_exactly(for_sale)
    end
  end
end
