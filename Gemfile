source "https://rubygems.org"

# Single source of truth for the Ruby version (keep Dockerfile ARG RUBY_VERSION in sync)
ruby file: ".ruby-version"

# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main"
gem "rails", "~> 8.1"
# The original asset pipeline for Rails [https://github.com/rails/sprockets-rails]
gem "sprockets-rails"
# Tailwind CSS for Rails [https://github.com/rails/tailwindcss-rails]
gem "tailwindcss-rails"
# Use sqlite3 as the database for Active Record
gem "sqlite3", ">= 1.4"
# Use the Puma web server [https://github.com/puma/puma]
gem "puma", ">= 5.0"
# Use JavaScript with ESM import maps [https://github.com/rails/importmap-rails]
gem "importmap-rails"
# Hotwire's SPA-like page accelerator [https://turbo.hotwired.dev]
gem "turbo-rails"
# Hotwire's modest JavaScript framework [https://stimulus.hotwired.dev]
gem "stimulus-rails"

# Use Kredis to get higher-level data types in Redis [https://github.com/rails/kredis]
# gem "kredis"

# Use Active Model has_secure_password [https://guides.rubyonrails.org/active_model_basics.html#securepassword]
# gem "bcrypt", "~> 3.1.7"

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem "tzinfo-data", platforms: %i[ windows jruby ]

# Reduces boot times through caching; required in config/boot.rb
gem "bootsnap", require: false

group :development, :test do
  # See https://guides.rubyonrails.org/debugging_rails_applications.html#debugging-with-the-debug-gem
  gem "debug", platforms: %i[ mri windows ], require: "debug/prelude"

  # Static analysis for security vulnerabilities [https://brakemanscanner.org/]
  gem "brakeman", require: false

  # Omakase Ruby styling [https://github.com/rails/rubocop-rails-omakase/]
  gem "rubocop-rails-omakase", require: false

  # RSpec for Rails testing
  gem "rspec-rails", "~> 8.0"
  gem "rails-controller-testing", "~> 1.0"
end

group :development do
  # Use console on exceptions pages [https://github.com/rails/web-console]
  gem "web-console"
end


# --- Everything App ----------------------------------------------
gem "nokogiri",          "~> 1.19"
gem "sidekiq",           "~> 8.1"
gem "redis",             "~> 6.0"
gem "sidekiq-scheduler", "~> 6.0"
gem "json"
gem "devise",            "~> 5.0"
gem "haml-rails",        "~> 3.1"
gem "aws-sdk-s3",        "~> 1.250", require: false
# -----------------------------------------------------------------

gem "kramdown", "~> 2.6"
gem "kramdown-parser-gfm", "~> 1.1"
