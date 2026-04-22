# frozen_string_literal: true

require_relative "lib/singleform_webhook/version"

Gem::Specification.new do |spec|
  spec.name          = "singleform_webhook"
  spec.version       = SingleformWebhook::VERSION
  spec.authors       = ["SingleForm"]
  spec.email         = ["support@singleform.ai"]

  spec.summary       = "Webhook signature verification for SingleForm"
  spec.description   = "Verify SingleForm webhook signatures with HMAC-SHA256. " \
                        "Works with Rails, Sinatra, and any Rack-based framework."
  spec.homepage      = "https://docs.singleform.ai"
  spec.license       = "MIT"
  spec.required_ruby_version = ">= 2.6.0"

  spec.metadata["homepage_uri"]    = spec.homepage
  spec.metadata["source_code_uri"] = "https://github.com/singleformai/singleform-rails-webhook"
  spec.metadata["changelog_uri"]   = "https://github.com/singleformai/singleform-rails-webhook/blob/main/CHANGELOG.md"

  spec.files = Dir[
    "lib/**/*.rb",
    "LICENSE",
    "README.md"
  ]
  spec.require_paths = ["lib"]

  spec.add_dependency "rack", ">= 2.0"

  spec.add_development_dependency "rspec", "~> 3.0"
  spec.add_development_dependency "rack-test", "~> 2.0"
end
