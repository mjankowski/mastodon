# frozen_string_literal: true

require 'rails_helper'

RSpec.describe DeleteAccountService::FeedsProcessor do
  describe '#call' do
    subject { described_class.new(account).call }

    let(:account) { Fabricate(:account) }
    let(:list) { Fabricate(:list, account: account) }
    let(:home_feed_key) { FeedManager.instance.key(:home, account.id) }
    let(:list_feed_key) { FeedManager.instance.key(:list, list.id) }

    before do
      redis.zadd(home_feed_key, 1, 1)
      redis.zadd(list_feed_key, 1, 1)
    end

    it 'clears the account home feed and owned list feeds' do
      expect { subject }
        .to change { redis.exists?(home_feed_key) }.from(true).to(false)
        .and change { redis.exists?(list_feed_key) }.from(true).to(false)
    end
  end
end
