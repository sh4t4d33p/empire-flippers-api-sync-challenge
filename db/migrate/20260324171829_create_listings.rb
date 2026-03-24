class CreateListings < ActiveRecord::Migration[8.1]
  def change
    create_table :listings do |t|
      t.bigint :listing_number, null: false
      t.decimal :listing_price, precision: 15, scale: 2
      t.text :summary
      t.string :listing_status
      t.string :source_id
      t.jsonb :source_payload, null: false, default: {}

      t.timestamps
    end

    add_index :listings, :listing_number, unique: true
    add_index :listings, :listing_status
    add_index :listings, :source_id
  end
end
