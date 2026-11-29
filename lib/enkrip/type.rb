# frozen_string_literal: true

module Enkrip
  # An attribute type that encrypts the value of another type (the subtype).
  #
  # Casting uses the subtype, so the in-memory value is always plaintext of the
  # right class. Only the value sent to the database is ciphertext.
  class Type < ActiveModel::Type::Value
    attr_reader :subtype, :purpose

    delegate :type, :cast, to: :subtype

    def initialize(subtype:, purpose: nil)
      super()
      @subtype = subtype
      @purpose = purpose
    end

    def serialize(value)
      plaintext = subtype.serialize(value)
      return if plaintext.nil?

      Enkrip.encrypt(plaintext, purpose: purpose)
    end

    def deserialize(value)
      return if value.nil?

      subtype.deserialize(Enkrip.decrypt(value, purpose: purpose))
    end

    # GCM uses a random nonce, so two ciphertexts of one value always differ.
    # Compare the decrypted old value with the new value instead.
    def changed_in_place?(raw_old_value, new_value)
      deserialize(raw_old_value) != new_value
    end
  end
end
