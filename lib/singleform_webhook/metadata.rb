# frozen_string_literal: true

module SingleformWebhook
  # Metadata about a verified webhook submission
  Metadata = Struct.new(:form_id, :timestamp, :nonce, :signature, :verified, keyword_init: true) do
    def initialize(form_id:, timestamp:, nonce:, signature:, verified: true)
      super(form_id: form_id, timestamp: timestamp, nonce: nonce, signature: signature, verified: verified)
    end
  end
end
