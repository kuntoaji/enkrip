# frozen_string_literal: true

require 'test_helper'

class TestEngine < Minitest::Test
  def test_version
    assert_equal '1.0.0', Enkrip::VERSION
  end

  def test_round_trip
    ciphertext = Enkrip.encrypt('hello world', purpose: :example)

    refute_includes ciphertext, 'hello world'
    assert_equal 'hello world', Enkrip.decrypt(ciphertext, purpose: :example)
  end

  def test_round_trip_without_purpose
    assert_equal 42, Enkrip.decrypt(Enkrip.encrypt(42))
  end

  def test_same_value_gives_different_ciphertext
    refute_equal Enkrip.encrypt('hello'), Enkrip.encrypt('hello')
  end

  def test_purpose_mismatch_raises
    ciphertext = Enkrip.encrypt('hello', purpose: :one)

    assert_raises(Enkrip::DecryptionError) { Enkrip.decrypt(ciphertext, purpose: :two) }
    assert_raises(Enkrip::DecryptionError) { Enkrip.decrypt(ciphertext) }
  end

  def test_tampered_ciphertext_raises
    ciphertext = Enkrip.encrypt('hello')
    tampered = ciphertext.sub(/\A./) { |char| char == 'A' ? 'B' : 'A' }

    assert_raises(Enkrip::DecryptionError) { Enkrip.decrypt(tampered) }
    assert_raises(Enkrip::DecryptionError) { Enkrip.decrypt('not a message') }
  end

  def test_ciphertext_from_another_key_raises
    other = Enkrip::Engine.new(secret: SecureRandom.hex(32), salt: SecureRandom.hex(16))

    assert_raises(Enkrip::DecryptionError) { Enkrip.decrypt(other.encrypt('hello')) }
  end

  def test_encrypt_nil_raises
    assert_raises(ArgumentError) { Enkrip.encrypt(nil) }
  end

  def test_short_secret_raises
    error = assert_raises(Enkrip::ConfigurationError) do
      Enkrip::Engine.new(secret: 'a' * 31, salt: SecureRandom.hex(16))
    end
    assert_match(/secret/, error.message)
  end

  def test_short_salt_raises
    error = assert_raises(Enkrip::ConfigurationError) do
      Enkrip::Engine.new(secret: SecureRandom.hex(32), salt: 'a' * 15)
    end
    assert_match(/salt/, error.message)
  end

  def test_nil_secret_raises
    assert_raises(Enkrip::ConfigurationError) { Enkrip.configure(secret: nil, salt: SecureRandom.hex(16)) }
  end

  def test_invalid_configure_keeps_current_engine
    engine = Enkrip.engine
    assert_raises(Enkrip::ConfigurationError) { Enkrip.configure(secret: '', salt: '') }

    assert_same engine, Enkrip.engine
  end

  def test_engine_without_configure_raises
    engine = Enkrip.engine
    Enkrip.instance_variable_set(:@engine, nil)

    assert_raises(Enkrip::ConfigurationError) { Enkrip.encrypt('hello') }
  ensure
    Enkrip.instance_variable_set(:@engine, engine)
  end
end
