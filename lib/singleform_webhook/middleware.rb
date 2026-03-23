# frozen_string_literal: true

require "json"

module SingleformWebhook
  # Rack middleware for SingleForm webhook verification
  #
  # @example config.ru
  #   use SingleformWebhook::Middleware, paths: ["/webhooks/singleform"]
  #
  # @example Rails application.rb
  #   config.middleware.use SingleformWebhook::Middleware, paths: ["/webhooks/singleform"]
  #
  class Middleware
    # @param app [#call] the Rack app
    # @param paths [Array<String>] URL paths to protect (default: all paths)
    # @param secret [String, nil] override global config secret
    # @param timestamp_tolerance [Integer, nil] override global config tolerance
    def initialize(app, paths: nil, secret: nil, timestamp_tolerance: nil)
      @app = app
      @paths = paths
      @verifier = Verifier.new(secret: secret, timestamp_tolerance: timestamp_tolerance)
    end

    def call(env)
      # Only verify configured paths (if specified)
      if @paths
        request_path = env["PATH_INFO"] || ""
        unless @paths.any? { |p| request_path.start_with?(p) }
          return @app.call(env)
        end
      end

      begin
        metadata = @verifier.verify_request(env)
        env["singleform"] = metadata
        @app.call(env)
      rescue Error => e
        error_response(e)
      rescue StandardError => e
        warn "SingleForm webhook validation error: #{e.message}"
        error_response_json(500, "INTERNAL_ERROR", "An unexpected error occurred during webhook validation")
      end
    end

    private

    def error_response(error)
      error_response_json(error.status_code, error.type, error.message)
    end

    def error_response_json(status, type, message)
      body = JSON.generate({
        success: false,
        error: {
          type: type,
          message: message
        }
      })

      [
        status,
        { "Content-Type" => "application/json" },
        [body]
      ]
    end
  end
end
