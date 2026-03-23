# frozen_string_literal: true

module SingleformWebhook
  # Rails controller concern for webhook verification
  #
  # @example
  #   class WebhooksController < ApplicationController
  #     include SingleformWebhook::ControllerHelpers
  #
  #     before_action :verify_singleform_webhook!
  #     skip_before_action :verify_authenticity_token
  #
  #     def create
  #       form_id = singleform_metadata.form_id
  #       # Your logic here
  #       singleform_success(submission_id: "123")
  #     end
  #   end
  module ControllerHelpers
    def self.included(base)
      base.include ResponseHelpers
    end

    # Verify the webhook signature from request headers
    #
    # Raises SingleformWebhook::Error on failure, which you can rescue
    # in your controller or let it propagate to a rescue_from handler.
    #
    # @raise [SingleformWebhook::Error]
    def verify_singleform_webhook!
      verifier = Verifier.new
      @singleform_metadata = verifier.verify_request(request.env)
    rescue SingleformWebhook::Error => e
      render json: {
        success: false,
        error: {
          type: e.type,
          message: e.message
        }
      }, status: e.status_code
    end

    # Access metadata about the verified webhook
    #
    # @return [SingleformWebhook::Metadata, nil]
    def singleform_metadata
      @singleform_metadata
    end
  end
end
