# frozen_string_literal: true

module Mastodon::CLI
  module ExecutionStrategy
    def self.build(strategy, **)
      { inline: Inline, threaded: Threaded }.fetch(strategy).new(**)
    end

    # Use caller connections and execute immediately
    class Inline
      def initialize(**); end

      def prepare!; end

      def executor
        @executor ||= Concurrent::ImmediateExecutor.new
      end

      def with_connection
        yield
      end

      def shutdown; end
    end

    # Use thread pool of new connections
    class Threaded
      def initialize(concurrency:)
        @concurrency = concurrency
      end

      def prepare!
        ActiveRecord::Base.establish_connection(
          ActiveRecord::Base.configurations.configs_for(env_name: Rails.env).first.configuration_hash
            .merge(pool: @concurrency + 1)
        )
        RedisConnection.establish_pool(@concurrency)
      end

      def executor
        @executor ||= Concurrent::FixedThreadPool.new(@concurrency)
      end

      def with_connection
        ActiveRecord::Base.connection_pool.with_connection do
          yield
        ensure
          RedisConnection.pool.checkin if Thread.current[:redis]
          Thread.current[:redis] = nil
        end
      end

      def shutdown
        if @executor
          @executor.shutdown
          @executor.wait_for_termination
        end
      end
    end
  end
end
