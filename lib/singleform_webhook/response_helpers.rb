# frozen_string_literal: true

module SingleformWebhook
  # Response helper methods for Rails controllers
  #
  # These match the Express middleware response helpers:
  #   res.singleformSuccess(data)
  #   res.singleformError(type, message, statusCode)
  #   res.singleformValidationError(fields, message, statusCode)
  module ResponseHelpers
    # Send a success response
    #
    # @param data [Hash] optional data to include in response
    #
    # @example
    #   singleform_success(submission_id: "12345", message: "Thank you!")
    def singleform_success(data = {})
      render json: { success: true, data: data }, status: :ok
    end

    # Send a business logic error
    #
    # @param type [String] error type (e.g., "DUPLICATE_SUBMISSION")
    # @param message [String] human-readable error message
    # @param status [Integer] HTTP status code (default: 400)
    #
    # @example
    #   singleform_error("DUPLICATE_SUBMISSION", "This email is already registered")
    def singleform_error(type, message, status: 400)
      render json: {
        success: false,
        error: {
          type: type,
          message: message
        }
      }, status: status
    end

    # Send field validation errors
    #
    # @param fields [Hash] field name => error message
    # @param message [String] overall error message
    # @param status [Integer] HTTP status code (default: 400)
    #
    # @example
    #   singleform_validation_error(
    #     { email: "Invalid email format", phone: "Phone number is required" }
    #   )
    def singleform_validation_error(fields, message: "Please correct the highlighted fields", status: 400)
      render json: {
        success: false,
        error: {
          type: "VALIDATION_FAILED",
          message: message,
          fields: fields
        }
      }, status: status
    end
  end
end
