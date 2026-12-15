# frozen_string_literal: true

require 'rails_helper'

RSpec.describe DeleteAccountService::ContentProcessor do
  describe '#call' do
    subject { described_class.new(account, reserve_username: true, skip_side_effects: true).call }

    let(:account) { Fabricate(:account) }
    let!(:status) { Fabricate(:status, account: account) }
    let!(:reported_status) { Fabricate(:status, account: account) }
    let!(:mention) { Fabricate(:mention, account: account) }
    let!(:media_attachment) { Fabricate(:media_attachment, account: account) }
    let!(:poll) { Fabricate(:poll, account: account) }
    let!(:notification) { Fabricate(:notification, activity: poll, type: :poll) }
    let!(:notification_request) { Fabricate(:notification_request, from_account: account) }

    before do
      Fabricate(:report, target_account: account, status_ids: [reported_status.id])
    end

    it 'purges content and generated notifications while retaining reported statuses' do
      expect { subject }
        .to change { reported_status.reload.deleted_at }.from(nil)

      expect(Status.exists?(status.id)).to be false
      expect(Mention.exists?(mention.id)).to be false
      expect(MediaAttachment.exists?(media_attachment.id)).to be false
      expect(Poll.exists?(poll.id)).to be false
      expect(Notification.exists?(notification.id)).to be false
      expect(NotificationRequest.exists?(notification_request.id)).to be false
    end
  end
end
