# frozen_string_literal: true

module SingleformWebhook
  class Configuration
    # Your webhook secret from SingleForm dashboard
    # Format: sf_secret_[64-char-hex]
    attr_accessor :secret

    # Maximum age of timestamp in seconds (default: 300 = 5 minutes)
    # Used to prevent replay attacks
    attr_accessor :timestamp_tolerance

    # Enable debug logging (default: false)
    attr_accessor :debug

    def initialize
      @secret = nil
      @timestamp_tolerance = 300
      @debug = false
    end

    def validate!
      raise ArgumentError, "SingleForm webhook secret is required. Get it from: Settings → Webhook Security" if secret.nil? || secret.empty?

      if secret && !secret.start_with?("sf_secret_")
        warn '[SingleformWebhook] Warning: Webhook secret should start with "sf_secret_". ' \
             "Make sure you copied it correctly from SingleForm dashboard."
      end
    end
  end

  class << self
    attr_writer :configuration

    def configuration
      @configuration ||= Configuration.new
    end

    def configure
      yield(configuration)
      configuration.validate!
      configuration
    end

    def reset_configuration!
      @configuration = Configuration.new
    end
  end
end
