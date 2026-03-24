require "rails_helper"

RSpec.describe DailyMarketplaceSyncJob, type: :job do
  describe "#perform" do
    it "runs listings import then hubspot sync" do
      importer = instance_double(EmpireFlippers::ListingsImporter)
      deals_sync = instance_double(HubspotSync::DealsSyncService)

      allow(EmpireFlippers::ListingsImporter).to receive(:new).and_return(importer)
      allow(HubspotSync::DealsSyncService).to receive(:new).and_return(deals_sync)
      allow(importer).to receive(:call)
      allow(deals_sync).to receive(:call)

      described_class.perform_now

      expect(importer).to have_received(:call).ordered
      expect(deals_sync).to have_received(:call).ordered
    end
  end
end
