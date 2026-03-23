# frozen_string_literal: true

require "singleform_webhook"
require "openssl"

RSpec.configure do |config|
  config.before(:each) do
    SingleformWebhook.reset_configuration!
  end
end

# Test helper to generate valid webhook headers
module WebhookTestHelper
  TEST_SECRET = "sf_secret_" + "a1b2c3d4e5f6" * 5 + "a1b2"

  def generate_signature(form_id:, timestamp:, nonce:, secret: TEST_SECRET)
    payload = "#{form_id}.#{timestamp}.#{nonce}"
    OpenSSL::HMAC.hexdigest("SHA256", secret, payload)
  end

  def valid_headers(form_id: "form_abc123", secret: TEST_SECRET, timestamp: nil, nonce: nil)
    ts = timestamp || Time.now.to_i.to_s
    n = nonce || SecureRandom.hex(16)
    sig = generate_signature(form_id: form_id, timestamp: ts, nonce: n, secret: secret)

    {
      "HTTP_X_SINGLEFORM_SIGNATURE" => sig,
      "HTTP_X_SINGLEFORM_TIMESTAMP" => ts,
      "HTTP_X_SINGLEFORM_NONCE"     => n,
      "HTTP_X_SINGLEFORM_FORM_ID"   => form_id,
    }
  end
end
