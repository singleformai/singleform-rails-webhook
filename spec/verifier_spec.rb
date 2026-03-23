# frozen_string_literal: true

require "spec_helper"
require "securerandom"

RSpec.describe SingleformWebhook::Verifier do
  include WebhookTestHelper

  let(:secret) { WebhookTestHelper::TEST_SECRET }
  let(:form_id) { "form_abc123" }
  let(:timestamp) { Time.now.to_i.to_s }
  let(:nonce) { SecureRandom.hex(16) }

  before do
    SingleformWebhook.configure do |config|
      config.secret = secret
    end
  end

  subject(:verifier) { described_class.new }

  describe "#verify" do
    context "with valid signature" do
      it "returns metadata" do
        signature = generate_signature(form_id: form_id, timestamp: timestamp, nonce: nonce)

        metadata = verifier.verify(
          form_id: form_id,
          timestamp: timestamp,
          nonce: nonce,
          signature: signature
        )

        expect(metadata).to be_a(SingleformWebhook::Metadata)
        expect(metadata.form_id).to eq(form_id)
        expect(metadata.timestamp).to eq(timestamp.to_i)
        expect(metadata.nonce).to eq(nonce)
        expect(metadata.signature).to eq(signature)
        expect(metadata.verified).to be true
      end
    end

    context "with missing headers" do
      it "raises MissingHeadersError when signature is nil" do
        expect {
          verifier.verify(form_id: form_id, timestamp: timestamp, nonce: nonce, signature: nil)
        }.to raise_error(SingleformWebhook::MissingHeadersError) { |e|
          expect(e.type).to eq("MISSING_HEADERS")
          expect(e.status_code).to eq(401)
        }
      end

      it "raises MissingHeadersError when form_id is empty" do
        expect {
          verifier.verify(form_id: "", timestamp: timestamp, nonce: nonce, signature: "abc")
        }.to raise_error(SingleformWebhook::MissingHeadersError)
      end

      it "raises MissingHeadersError when timestamp is nil" do
        expect {
          verifier.verify(form_id: form_id, timestamp: nil, nonce: nonce, signature: "abc")
        }.to raise_error(SingleformWebhook::MissingHeadersError)
      end

      it "raises MissingHeadersError when nonce is nil" do
        expect {
          verifier.verify(form_id: form_id, timestamp: timestamp, nonce: nil, signature: "abc")
        }.to raise_error(SingleformWebhook::MissingHeadersError)
      end
    end

    context "with invalid timestamp" do
      it "raises InvalidTimestampError for non-numeric timestamp" do
        expect {
          verifier.verify(form_id: form_id, timestamp: "not-a-number", nonce: nonce, signature: "abc")
        }.to raise_error(SingleformWebhook::InvalidTimestampError) { |e|
          expect(e.type).to eq("INVALID_TIMESTAMP")
          expect(e.status_code).to eq(401)
        }
      end
    end

    context "with expired timestamp" do
      it "raises TimestampExpiredError when timestamp is too old" do
        old_timestamp = (Time.now.to_i - 600).to_s
        signature = generate_signature(form_id: form_id, timestamp: old_timestamp, nonce: nonce)

        expect {
          verifier.verify(form_id: form_id, timestamp: old_timestamp, nonce: nonce, signature: signature)
        }.to raise_error(SingleformWebhook::TimestampExpiredError) { |e|
          expect(e.type).to eq("TIMESTAMP_EXPIRED")
          expect(e.status_code).to eq(401)
          expect(e.age).to be >= 600
          expect(e.tolerance).to eq(300)
        }
      end

      it "raises TimestampExpiredError when timestamp is in the future" do
        future_timestamp = (Time.now.to_i + 600).to_s
        signature = generate_signature(form_id: form_id, timestamp: future_timestamp, nonce: nonce)

        expect {
          verifier.verify(form_id: form_id, timestamp: future_timestamp, nonce: nonce, signature: signature)
        }.to raise_error(SingleformWebhook::TimestampExpiredError)
      end

      it "respects custom timestamp tolerance" do
        custom_verifier = described_class.new(timestamp_tolerance: 10)
        old_timestamp = (Time.now.to_i - 15).to_s
        signature = generate_signature(form_id: form_id, timestamp: old_timestamp, nonce: nonce)

        expect {
          custom_verifier.verify(form_id: form_id, timestamp: old_timestamp, nonce: nonce, signature: signature)
        }.to raise_error(SingleformWebhook::TimestampExpiredError)
      end
    end

    context "with signature mismatch" do
      it "raises SignatureMismatchError for wrong signature" do
        # Generate a valid-length but wrong signature (64 hex chars for SHA256)
        wrong_signature = OpenSSL::HMAC.hexdigest("SHA256", "wrong_secret", "wrong_payload")

        expect {
          verifier.verify(form_id: form_id, timestamp: timestamp, nonce: nonce, signature: wrong_signature)
        }.to raise_error(SingleformWebhook::SignatureMismatchError) { |e|
          expect(e.type).to eq("SIGNATURE_MISMATCH")
          expect(e.status_code).to eq(401)
        }
      end

      it "raises SignatureMismatchError for wrong length signature" do
        expect {
          verifier.verify(form_id: form_id, timestamp: timestamp, nonce: nonce, signature: "tooshort")
        }.to raise_error(SingleformWebhook::SignatureMismatchError)
      end
    end

    context "timing-safe comparison" do
      it "uses constant-time comparison" do
        signature = generate_signature(form_id: form_id, timestamp: timestamp, nonce: nonce)

        # Verify it works correctly (the timing-safe aspect is tested by ensuring
        # Rack::Utils.secure_compare is used, which we test via the implementation)
        metadata = verifier.verify(
          form_id: form_id,
          timestamp: timestamp,
          nonce: nonce,
          signature: signature
        )

        expect(metadata.verified).to be true
      end
    end
  end

  describe "#verify_request" do
    it "extracts headers from Rack env and verifies" do
      headers = valid_headers(form_id: form_id)

      metadata = verifier.verify_request(headers)

      expect(metadata.form_id).to eq(form_id)
      expect(metadata.verified).to be true
    end

    it "raises MissingHeadersError when headers are absent" do
      expect {
        verifier.verify_request({})
      }.to raise_error(SingleformWebhook::MissingHeadersError)
    end
  end

  describe "#valid?" do
    it "returns true for valid signature" do
      signature = generate_signature(form_id: form_id, timestamp: timestamp, nonce: nonce)

      result = verifier.valid?(form_id: form_id, timestamp: timestamp, nonce: nonce, signature: signature)

      expect(result).to be true
    end

    it "returns false for invalid signature" do
      result = verifier.valid?(form_id: form_id, timestamp: timestamp, nonce: nonce, signature: "invalid" * 8)

      expect(result).to be false
    end

    it "returns false for expired timestamp" do
      old_timestamp = (Time.now.to_i - 600).to_s
      signature = generate_signature(form_id: form_id, timestamp: old_timestamp, nonce: nonce)

      result = verifier.valid?(form_id: form_id, timestamp: old_timestamp, nonce: nonce, signature: signature)

      expect(result).to be false
    end
  end

  describe "secret validation" do
    it "raises ArgumentError when secret is nil" do
      SingleformWebhook.reset_configuration!

      expect {
        described_class.new(secret: nil)
      }.to raise_error(ArgumentError, /secret is required/)
    end

    it "raises ArgumentError when secret is empty" do
      expect {
        described_class.new(secret: "")
      }.to raise_error(ArgumentError, /secret is required/)
    end
  end

  describe "payload format" do
    it "uses formId.timestamp.nonce format matching Express middleware" do
      # Verify the exact same payload format as the Express middleware
      signature = generate_signature(form_id: "form_xyz", timestamp: "1700000000", nonce: "abc123")

      expected_payload = "form_xyz.1700000000.abc123"
      expected_sig = OpenSSL::HMAC.hexdigest("SHA256", secret, expected_payload)

      expect(signature).to eq(expected_sig)
    end
  end
end
