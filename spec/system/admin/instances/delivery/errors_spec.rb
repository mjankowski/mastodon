# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Admin::Instances::Delivery::Errors' do
  let(:current_user) { Fabricate(:admin_user) }
  let(:domain) { 'example.com' }
  let(:tracker) { DeliveryFailureTracker.new(domain) }

  before do
    Fabricate(:account, domain: domain)
    Instance.refresh
    sign_in current_user
  end

  describe 'Clearing delivery errors' do
    before { tracker.track_failure! }

    it 'clears recorded failures and updates the availability display' do
      visit admin_instance_path(domain)

      expect { click_on I18n.t('admin.instances.delivery.clear') }
        .to change(tracker, :days).from(1).to(0)

      expect(page)
        .to have_current_path(admin_instance_path(domain))
        .and have_text(I18n.t('admin.instances.availability.no_failures_recorded'))
        .and have_no_link(I18n.t('admin.instances.delivery.clear'))
    end
  end
end
