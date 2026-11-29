1.0.0:
  * Breaking: Enkrip 1.0 cannot read data that Enkrip 0.1.x wrote. Use MIGRATION.md to move 0.1.x data to Active Record Encryption.
  * Breaking: require Ruby 3.2 or newer and Active Record 8.0 or 8.1.
  * Breaking: replace `enkrip_configure` with the `enkrip` macro, which uses a custom attribute type instead of callbacks.
  * Breaking: replace the `ENKRIP_LENGTH`, `ENKRIP_SALT`, and `ENKRIP_SECRET` environment variables with `Enkrip.configure(secret:, salt:)`.
  * Breaking: replace `Enkrip::Engine.encrypt` and `Enkrip::Engine.decrypt` with `Enkrip.encrypt` and `Enkrip.decrypt`.
  * Breaking: remove the `Enkrip::KEY`, `Enkrip::SECRET`, `Enkrip::SALT`, `Enkrip::LENGTH`, and `ENCRYPTED_CONFIG` constants.
  * Breaking: raise `Enkrip::DecryptionError` instead of returning `nil` when a value cannot be decrypted.
  * Encrypt with AES-256-GCM, a SHA256 key, and the JSON serializer. Pin every option, so Rails `load_defaults` cannot change the format.
  * Encrypt empty strings. Enkrip 0.1.x stored them as plaintext.
  * Fix dirty tracking: a record loaded from the database is no longer marked as changed.
  * Keep plaintext in memory when a save fails.
  * Encrypt values written with `update_columns` and `insert_all`.

0.1.0:
  * Add Enkrip's configuration
  * Implement encryption and decryption
  * Create `Enkrip::Model` and `Enkrip::Engine`

0.0.0:
  * Initial commit
