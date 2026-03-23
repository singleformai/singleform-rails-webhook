# frozen_string_literal: true

require "openssl"
require "rack/utils"

module SingleformWebhook
  class Verifier
    attr_reader :secret, :timestamp_tolerance, :debug

    # Create a new verifier
    #
    # @param secret [String] webhook secret (sf_secret_...)
    # @param timestamp_tolerance [Integer] max age in seconds (default: 300)
    # @param debug [Boolean] enable debug logging (default: false)
    def initialize(secret: nil, timestamp_tolerance: nil, debug: nil)
      config = SingleformWebhook.configuration
      @secret = secret || config.secret
      @timestamp_tolerance = timestamp_tolerance || config.timestamp_tolerance
      @debug = debug.nil? ? config.debug : debug

      raise ArgumentError, "SingleForm webhook secret is required. Get it from: Settings → Webhook Security" if @secret.nil? || @secret.empty?
    end

    # Verify a webhook request from a Rack environment hash
    #
    # @param env [Hash] Rack environment
    # @return [Metadata] verified metadata
    # @raise [MissingHeadersError, InvalidTimestampError, TimestampExpiredError, SignatureMismatchError]
    def verify_request(env)
      signature = env["HTTP_X_SINGLEFORM_SIGNATURE"]
      timestamp = env["HTTP_X_SINGLEFORM_TIMESTAMP"]
      nonce     = env["HTTP_X_SINGLEFORM_NONCE"]
      form_id   = env["HTTP_X_SINGLEFORM_FORM_ID"]

      verify(
        form_id:   form_id,
        timestamp: timestamp,
        nonce:     nonce,
        signature: signature
      )
    end

    # Verify webhook signature manually
    #
    # @param form_id [String] form ID from header
    # @param timestamp [String] timestamp from header
    # @param nonce [String] nonce from header
    # @param signature [String] signature from header
    # @return [Metadata] verified metadata
    # @raise [MissingHeadersError, InvalidTimestampError, TimestampExpiredError, SignatureMismatchError]
    def verify(form_id:, timestamp:, nonce:, signature:)
      log("Validating webhook request") if debug

      # Validate required headers
      if [signature, timestamp, nonce, form_id].any? { |h| h.nil? || h.empty? }
        raise MissingHeadersError
      end

      if debug
        log("Headers received: form_id=#{form_id}, timestamp=#{timestamp}, " \
            "nonce=#{nonce[0..9]}..., signature=#{signature[0..19]}...")
      end

      # Validate timestamp format
      request_time = Integer(timestamp, exception: false)
      raise InvalidTimestampError if request_time.nil?

      # Check timestamp to prevent replay attacks
      now = Time.now.to_i
      age = (now - request_time).abs

      if age > timestamp_tolerance
        raise TimestampExpiredError.new(age, timestamp_tolerance)
      end

      log("Timestamp valid (age: #{age}s)") if debug

      # Reconstruct signature payload: formId.timestamp.nonce
      signature_payload = "#{form_id}.#{timestamp}.#{nonce}"

      # Calculate expected signature
      expected_signature = OpenSSL::HMAC.hexdigest("SHA256", secret, signature_payload)

      if debug
        log("Verifying signature...")
        log("  Payload: #{signature_payload}")
        log("  Expected: #{expected_signature[0..19]}...")
        log("  Received: #{signature[0..19]}...")
      end

      # Compare signatures (timing-safe)
      unless secure_compare(signature, expected_signature)
        raise SignatureMismatchError
      end

      log("Signature verified successfully!") if debug

      Metadata.new(
        form_id:   form_id,
        timestamp: request_time,
        nonce:     nonce,
        signature: signature,
        verified:  true
      )
    end

    # Verify signature and return boolean (no exceptions)
    #
    # @return [Boolean]
    def valid?(form_id:, timestamp:, nonce:, signature:)
      verify(form_id: form_id, timestamp: timestamp, nonce: nonce, signature: signature)
      true
    rescue Error
      false
    end

    private

    def secure_compare(a, b)
      return false unless a.bytesize == b.bytesize

      Rack::Utils.secure_compare(a, b)
    rescue StandardError
      raise InvalidSignatureError
    end

    def log(message)
      puts "[SingleForm] #{message}"
    end
  end
end
