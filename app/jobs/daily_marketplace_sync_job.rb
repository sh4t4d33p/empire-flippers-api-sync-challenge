class DailyMarketplaceSyncJob < ApplicationJob
  queue_as :default

  def perform
    EmpireFlippers::ListingsImporter.new.call
    HubspotSync::DealsSyncService.new.call
  end
end
