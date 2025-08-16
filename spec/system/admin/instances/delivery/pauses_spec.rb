# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Admin::Instances::Delivery::Pauses' do
  let(:current_user) { Fabricate(:admin_user) }
  let(:domain) { 'example.com' }
  let(:tracker) { DeliveryFailureTracker.new(domain) }

  before do
    Fabricate(:account, domain: domain)
    Instance.refresh
    sign_in current_user
  end

  describe 'Restarting delivery' do
    before do
      tracker.track_failure!
      Fabricate(:unavailable_domain, domain: domain)
    end

    it 'marks the instance available again and clears recorded failures' do
      visit admin_instance_path(domain)

      expect { click_on I18n.t('admin.instances.delivery.restart') }
        .to change { UnavailableDomain.exists?(domain: domain) }.from(true).to(false)
        .and change(tracker, :days).from(1).to(0)
        .and change(Admin::ActionLog, :count).by(1)

      expect(page)
        .to have_current_path(admin_instance_path(domain))
        .and have_text(I18n.t('admin.instances.availability.no_failures_recorded'))
        .and have_link(I18n.t('admin.instances.delivery.stop'))
    end
  end

  describe 'Stopping delivery' do
    it 'marks the instance unavailable and offers to restart delivery' do
      visit admin_instance_path(domain)

      expect { click_on I18n.t('admin.instances.delivery.stop') }
        .to change { UnavailableDomain.exists?(domain: domain) }.from(false).to(true)
        .and change(Admin::ActionLog, :count).by(1)

      expect(page)
        .to have_current_path(admin_instance_path(domain))
        .and have_link(I18n.t('admin.instances.delivery.restart'))
        .and have_no_link(I18n.t('admin.instances.delivery.stop'))
    end
  end
end
