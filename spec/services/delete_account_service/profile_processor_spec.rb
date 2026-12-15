# frozen_string_literal: true

require 'rails_helper'

RSpec.describe DeleteAccountService::ProfileProcessor do
  describe '#call' do
    subject { described_class.new(account, reserve_username: reserve_username, suspended_at: suspended_at).call }

    let(:reserve_username) { true }
    let(:suspended_at) { nil }

    let(:account) do
      Fabricate(
        :account,
        display_name: 'Alice',
        note: 'A profile',
        locked: true,
        silenced: true,
        discoverable: true,
        avatar: attachment_fixture('attachment.jpg'),
        header: attachment_fixture('attachment.jpg'),
        avatar_description: 'An avatar',
        header_description: 'A header'
      )
    end

    it 'scrubs the retained profile and records the deletion request' do
      expect { subject }
        .to change { account.reload.requested_deletion_at }.from(nil)

      expect(account).to have_attributes(
        display_name: '',
        note: '',
        locked: false,
        silenced_at: nil,
        discoverable: false,
        avatar_file_name: nil,
        header_file_name: nil,
        avatar_description: '',
        header_description: ''
      )
    end

    context 'when not reserving the username' do
      let(:reserve_username) { false }

      it 'leaves the profile unchanged' do
        expect { subject }
          .to(not_change { account.reload.attributes })
      end
    end

    context 'with a suspension timestamp' do
      let(:suspended_at) { 1.day.ago.change(usec: 0) }

      it 'scrubs the profile and records a local suspension instead of a deletion request' do
        expect { subject }
          .to change { account.reload.suspended_at }.from(nil).to(suspended_at)
          .and(not_change { account.reload.requested_deletion_at })

        expect(account).to have_attributes(
          suspension_origin: 'local',
          display_name: '',
          note: ''
        )
      end
    end
  end
end
