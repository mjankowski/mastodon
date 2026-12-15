# frozen_string_literal: true

require 'rails_helper'

RSpec.describe DeleteAccountService::UserProcessor do
  describe '#call' do
    subject { described_class.new(account, reserve_email: reserve_email).call }

    let(:account) { Fabricate(:account) }
    let(:user) { account.user }
    let!(:unused_invite) { Fabricate(:invite, user: user) }

    context 'when reserving the email' do
      let(:reserve_email) { true }

      it 'disables the user and removes unused invites while retaining the user record' do
        expect { subject }
          .to change { account.user.reload.disabled? }.from(false).to(true)
          .and change { Invite.exists?(unused_invite.id) }.from(true).to(false)

        expect(account.user.reload).to be_persisted
      end
    end

    context 'when not reserving the email' do
      let(:reserve_email) { false }

      it 'destroys the user and invites while retaining the account record' do
        expect { subject }
          .to change { User.exists?(user.id) }.from(true).to(false)
          .and change { Invite.exists?(unused_invite.id) }.from(true).to(false)

        expect(account.reload).to be_persisted
      end
    end
  end
end
