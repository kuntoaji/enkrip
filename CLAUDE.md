# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

Enkrip is a Ruby gem that encrypts Active Record attributes with `ActiveSupport::MessageEncryptor` (AES-256-GCM). Version 1.0 is a learning rewrite; the README still marks the gem as deprecated for production in favor of Active Record Encryption. Supported versions: Ruby `>= 3.2`, Active Record `>= 8.0, < 9` (see `enkrip.gemspec`).

## Commands

- Install dependencies: `bundle install`
- Run tests and RuboCop (default Rake task): `bundle exec rake`
- Run only tests: `bundle exec rake test`
- Run only RuboCop: `bundle exec rubocop`
- Run one test file: `bundle exec ruby -Itest test/test_model.rb`
- Run one test method: `bundle exec ruby -Itest test/test_model.rb -n test_loaded_record_is_not_dirty`
- Test against Active Record 8.0: prefix a command with `BUNDLE_GEMFILE=gemfiles/activerecord_8_0.gemfile` (run `bundle install` with that prefix first).
- Build the gem: `gem build enkrip.gemspec`

Lockfiles are not committed (`.gitignore`): each CI job resolves gems for its own Ruby, because RuboCop dependencies on Ruby 4 need Ruby 3.3+. `gemfiles/activerecord_8_0.gemfile` pins `json < 3`, because Active Support 8.0 passes `quirks_mode` to `JSON.generate`, which json 3.x rejects.

`spec.files` lists `lib/**/*.rb` and the four top-level docs explicitly. A new file outside `lib/` does not ship unless you add it there.

CI (`.github/workflows/ci.yml`) runs Ruby 3.2 to 4.0 against both Gemfiles, plus a RuboCop job. Actions are pinned to commit SHAs.

## Architecture

- `lib/enkrip.rb` defines the error classes (`Error`, `ConfigurationError`, `DecryptionError`) and the module API: `Enkrip.configure(secret:, salt:)`, `Enkrip.engine`, `Enkrip.encrypt`, `Enkrip.decrypt`. `configure` builds the engine at once, so bad values fail at boot. `engine` raises `ConfigurationError` before `configure`.
- `lib/enkrip/engine.rb` validates the secret (>= 32 bytes) and the salt (>= 16 bytes), derives the key with `KeyGenerator` (SHA256, 2**16 iterations), and builds one `MessageEncryptor` with every option pinned (`aes-256-gcm`, `serializer: :json`). `encrypt(nil)` raises `ArgumentError`. `decrypt` raises `DecryptionError` on a purpose mismatch (a `nil` result) and on `InvalidMessage`. It never returns `nil`.
- `lib/enkrip/type.rb` is `Enkrip::Type < ActiveModel::Type::Value`. It wraps a subtype: `cast` and `type` delegate to the subtype; `serialize` encrypts `subtype.serialize(value)`; `deserialize` decrypts, then calls `subtype.deserialize`. `nil` stays `nil`; empty strings are encrypted. `changed_in_place?` compares decrypted values, because GCM ciphertext differs on every call.
- `lib/enkrip/model.rb` is an `ActiveSupport::Concern` with one macro, `enkrip(*names, type: :string, purpose: nil, **options)`. It calls `attribute name, Enkrip::Type.new(subtype: ActiveRecord::Type.lookup(type, **options), purpose:)`. `ActiveRecord::Type.lookup` is `:nodoc:` API, and it needs the adapter config when the model class loads.
- `test/test_helper.rb` configures Enkrip with random `SecureRandom` values, builds an in-memory SQLite schema, and defines `ExampleModel`. Tests are `Minitest::Test` classes in `test/test_engine.rb` and `test/test_model.rb`.

## Gotchas

- Encrypted columns must be `text`, whatever the attribute type.
- `where(attr: value)` and `update_all(attr: value)` send the value through the type. `where` cannot match (random nonce). `update_all` with a ciphertext encrypts it a second time; use raw SQL in tests that need to plant a ciphertext.
- 1.0 cannot read 0.1.x data. `MIGRATION.md` covers moving 0.1.x data to Active Record Encryption.

## Release notes

Record user-visible changes in `CHANGELOG.md` and bump `Enkrip::VERSION` in `lib/enkrip/version.rb`.
