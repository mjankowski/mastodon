# frozen_string_literal: true

require 'rails_helper'

RSpec.describe DeleteAccountService::AssociationsProcessor do
  describe 'ASSOCIATIONS_WITHOUT_SIDE_EFFECTS' do
    it 'is a subset of ASSOCIATIONS_ON_PURGE' do
      expect(described_class::ASSOCIATIONS_WITHOUT_SIDE_EFFECTS - described_class::ASSOCIATIONS_ON_PURGE).to eq []
    end
  end

  describe '#call' do
    subject { described_class.new(account, reserve_username: reserve_username).call }

    let(:account) { Fabricate(:account) }
    let!(:report) { Fabricate(:report, account: account) }
    let!(:targeted_report) { Fabricate(:report, target_account: account) }
    let!(:targeted_moderation_note) { Fabricate(:account_moderation_note, target_account: account) }

    shared_examples 'purges common associations' do
      let!(:account_note) { Fabricate(:account_note, account: account) }
      let!(:follow) { Fabricate(:follow, account: account) }

      it 'deletes associations and runs destruction callbacks without destroying the account' do
        expect { subject }
          .to change { AccountNote.exists?(account_note.id) }.from(true).to(false)
          .and change { Follow.exists?(follow.id) }.from(true).to(false)
          .and change { follow.target_account.reload.followers_count }.from(1).to(0)

        expect(account.reload).to be_persisted
      end
    end

    context 'when reserving the username' do
      let(:reserve_username) { true }

      it_behaves_like 'purges common associations'

      it 'preserves moderation records' do
        expect { subject }
          .to not_change { Report.exists?(report.id) }
          .and not_change { Report.exists?(targeted_report.id) }
          .and(not_change { AccountModerationNote.exists?(targeted_moderation_note.id) })
      end
    end

    context 'when not reserving the username' do
      let(:reserve_username) { false }

      it_behaves_like 'purges common associations'

      it 'destroys moderation records' do
        expect { subject }
          .to change { Report.exists?(report.id) }.from(true).to(false)
          .and change { Report.exists?(targeted_report.id) }.from(true).to(false)
          .and change { AccountModerationNote.exists?(targeted_moderation_note.id) }.from(true).to(false)
      end
    end
  end
end
