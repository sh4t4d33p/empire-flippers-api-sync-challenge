class Listing < ApplicationRecord
  scope :for_sale, -> { where(listing_status: "For Sale") }

  validates :listing_number, presence: true, uniqueness: true
  validates :hubspot_deal_id, uniqueness: true, allow_nil: true
end
