# frozen_string_literal: true

require 'rails_helper'

RSpec.describe DeleteAccountService::ReferencesProcessor do
  describe '#call' do
    subject { described_class.new(account).call }

    let(:account) { Fabricate(:account) }
    let(:status) { Fabricate(:status) }
    let!(:favourite) { Fabricate(:favourite, account: account, status: status) }
    let!(:bookmark) { Fabricate(:bookmark, account: account, status: status) }

    it 'removes favourites and bookmarks and updates the favourite count without deleting the status' do
      expect { subject }
        .to change { Favourite.exists?(favourite.id) }.from(true).to(false)
        .and change { Bookmark.exists?(bookmark.id) }.from(true).to(false)
        .and change { status.reload.favourites_count }.from(1).to(0)

      expect(status.reload).to be_persisted
    end
  end
end
