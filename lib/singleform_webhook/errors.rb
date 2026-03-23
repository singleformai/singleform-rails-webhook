# frozen_string_literal: true

module SingleformWebhook
  # Base error class for SingleForm webhook validation
  class Error < StandardError
    attr_reader :type, :status_code

    def initialize(type, message, status_code = 401)
      @type = type
      @status_code = status_code
      super(message)
    end
  end

  # Raised when required SingleForm headers are missing
  class MissingHeadersError < Error
    def initialize(message = "Missing required SingleForm headers. Ensure your mobile app is up to date.")
      super("MISSING_HEADERS", message, 401)
    end
  end

  # Raised when the timestamp header is not a valid integer
  class InvalidTimestampError < Error
    def initialize(message = "Invalid timestamp format")
      super("INVALID_TIMESTAMP", message, 401)
    end
  end

  # Raised when the timestamp is outside the allowed tolerance window
  class TimestampExpiredError < Error
    attr_reader :age, :tolerance

    def initialize(age, tolerance)
      @age = age
      @tolerance = tolerance
      super("TIMESTAMP_EXPIRED", "Request timestamp is too old (#{age}s > #{tolerance}s). This prevents replay attacks.", 401)
    end
  end

  # Raised when the HMAC signature does not match
  class SignatureMismatchError < Error
    def initialize(message = "Signature verification failed. Check your webhook secret.")
      super("SIGNATURE_MISMATCH", message, 401)
    end
  end

  # Raised when signature comparison fails (e.g., length mismatch)
  class InvalidSignatureError < Error
    def initialize(message = "Signature comparison failed. Signatures must be same length.")
      super("INVALID_SIGNATURE", message, 401)
    end
  end
end
