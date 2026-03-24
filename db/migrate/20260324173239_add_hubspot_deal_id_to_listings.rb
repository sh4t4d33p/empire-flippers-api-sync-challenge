class AddHubspotDealIdToListings < ActiveRecord::Migration[8.1]
  def change
    add_column :listings, :hubspot_deal_id, :string
    add_index :listings, :hubspot_deal_id, unique: true
  end
end
