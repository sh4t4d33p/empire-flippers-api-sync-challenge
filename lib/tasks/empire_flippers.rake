namespace :empire_flippers do
  desc "Import listings from Empire Flippers API into database"
  task import_listings: :environment do
    imported_count = EmpireFlippers::ListingsImporter.new.call
    puts "Imported or updated #{imported_count} listings"
  end

  desc "Sync For Sale listings to HubSpot deals"
  task sync_hubspot_deals: :environment do
    result = HubspotSync::DealsSyncService.new.call
    puts "HubSpot sync result: #{result}"
  end

  desc "Run full daily pipeline now (import + HubSpot sync)"
  task run_daily_sync: :environment do
    DailyMarketplaceSyncJob.perform_now
    puts "Daily marketplace sync completed"
  end
end
