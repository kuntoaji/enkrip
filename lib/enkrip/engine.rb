# frozen_string_literal: true

module Enkrip
  # Encrypts and decrypts single values with AES-256-GCM.
  #
  # Every option is pinned, so the Rails `load_defaults` setting cannot change
  # the message format. The JSON serializer never deserializes Ruby objects.
  class Engine
    CIPHER = 'aes-256-gcm'
    MIN_SECRET_BYTES = 32
    MIN_SALT_BYTES = 16
    KEY_ITERATIONS = 2**16

    def initialize(secret:, salt:)
      validate!(:secret, secret, MIN_SECRET_BYTES)
      validate!(:salt, salt, MIN_SALT_BYTES)

      key = ActiveSupport::KeyGenerator
            .new(secret, hash_digest_class: OpenSSL::Digest::SHA256, iterations: KEY_ITERATIONS)
            .generate_key(salt, ActiveSupport::MessageEncryptor.key_len(CIPHER))
      @encryptor = ActiveSupport::MessageEncryptor.new(key, cipher: CIPHER, serializer: :json)
    end

    # A nil value is not allowed: decrypt uses a nil result to detect a purpose mismatch.
    def encrypt(value, purpose: nil)
      raise ArgumentError, 'Enkrip cannot encrypt nil' if value.nil?

      @encryptor.encrypt_and_sign(value, purpose: purpose)
    end

    # Raises DecryptionError instead of returning nil, so a wrong key or
    # purpose cannot silently replace stored data with nil.
    def decrypt(value, purpose: nil)
      result = @encryptor.decrypt_and_verify(value, purpose: purpose)
      raise DecryptionError, 'Enkrip cannot decrypt the value: the purpose does not match' if result.nil?

      result
    rescue ActiveSupport::MessageEncryptor::InvalidMessage
      raise DecryptionError, 'Enkrip cannot decrypt the value: the message is invalid or the key is wrong'
    end

    def inspect
      "#<#{self.class.name} cipher=#{CIPHER}>"
    end

    private

    def validate!(name, value, min_bytes)
      return if value.is_a?(String) && value.bytesize >= min_bytes

      raise ConfigurationError, "Enkrip #{name} must be a String of at least #{min_bytes} bytes"
    end
  end
end
