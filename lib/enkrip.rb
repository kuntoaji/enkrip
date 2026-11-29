# frozen_string_literal: true

require 'active_record'

# Encrypts Active Record attributes with ActiveSupport::MessageEncryptor.
module Enkrip
  class Error < StandardError; end
  class ConfigurationError < Error; end
  class DecryptionError < Error; end

  class << self
    # Builds the engine at once, so a bad secret or salt fails at boot.
    # A failed call keeps the current engine.
    def configure(secret:, salt:)
      @engine = Engine.new(secret: secret, salt: salt)
      nil
    end

    def engine
      @engine || raise(ConfigurationError, 'Enkrip is not configured. Call Enkrip.configure first.')
    end

    def encrypt(value, purpose: nil)
      engine.encrypt(value, purpose: purpose)
    end

    def decrypt(value, purpose: nil)
      engine.decrypt(value, purpose: purpose)
    end
  end
end

require_relative 'enkrip/version'
require_relative 'enkrip/engine'
require_relative 'enkrip/type'
require_relative 'enkrip/model'
