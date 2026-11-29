[![Gem Version](https://badge.fury.io/rb/enkrip.svg)](https://badge.fury.io/rb/enkrip)

# Enkrip

> [!WARNING]
> **Enkrip is deprecated for production use.** Version 1.0 is a learning rewrite for Rails 8. For production, use [Active Record Encryption](https://guides.rubyonrails.org/active_record_encryption.html), which is built into Rails 7.0 and newer and supports key rotation and queries on encrypted columns. To move existing Enkrip data, follow [MIGRATION.md](MIGRATION.md).

Enkrip encrypts Active Record attributes with [ActiveSupport::MessageEncryptor](https://api.rubyonrails.org/classes/ActiveSupport/MessageEncryptor.html) (AES-256-GCM). Each encrypted attribute uses a custom attribute type, so:

* The value in memory is always plaintext of the right class (`String`, `Integer`, `BigDecimal`, and so on).
* Only the value in the database is ciphertext.
* Validations, dirty tracking, `update_columns`, and `insert_all` work as usual.

## Requirements

* Ruby 3.2 or newer
* Active Record 8.0 or 8.1

## Installation

Add `enkrip` to your Gemfile and run `bundle install`:

```ruby
gem 'enkrip'
```

## Configuration

Enkrip needs a secret (at least 32 bytes) and a salt (at least 16 bytes). Generate them:

```ruby
require 'securerandom'
SecureRandom.hex(32) # secret
SecureRandom.hex(16) # salt
```

Store both values in Rails credentials (`bin/rails credentials:edit`) or in a secrets manager. Do not put them in a plaintext `.env` file:

```yaml
enkrip:
  secret: <64 hex characters>
  salt: <32 hex characters>
```

Then configure Enkrip in an initializer. `Enkrip.configure` raises `Enkrip::ConfigurationError` if a value is missing or too short, so a bad value stops the app at boot:

```ruby
# config/initializers/enkrip.rb
Enkrip.configure(
  secret: Rails.application.credentials.dig(:enkrip, :secret),
  salt: Rails.application.credentials.dig(:enkrip, :salt)
)
```

## Usage

Use the `text` column type for encrypted attributes, whatever the attribute type is:

```ruby
class CreatePosts < ActiveRecord::Migration[8.1]
  def change
    create_table :posts do |t|
      t.text :my_string
      t.text :my_numeric
      t.text :price

      t.timestamps
    end
  end
end
```

Declare the encrypted attributes with `enkrip`. The `type` option and any other options select the attribute type, as in `attribute name, type, **options`. The default type is `:string`:

```ruby
class Post < ApplicationRecord
  include Enkrip::Model

  enkrip :my_string, purpose: :post
  enkrip :my_numeric, type: :integer, purpose: :post
  enkrip :price, type: :decimal, precision: 10, scale: 2

  validates :my_numeric, numericality: { greater_than: 0 }
  validates :my_string, presence: true
end
```

`purpose` is optional. A value encrypted with one purpose cannot be decrypted with another purpose, so a ciphertext copied from one column into another column does not decrypt.

```ruby
post = Post.create!(my_string: 'aloha', my_numeric: '5', price: '9.99')
post.my_numeric # => 5

ActiveRecord::Base.connection.select_value('SELECT my_string FROM posts LIMIT 1')
# => "Miiym4QLKiYHFVvl...--qq96w95UU1DZc+Qg--qJ4hDjx27d7KXqGAAq5vcw==" (ciphertext--nonce--auth tag)

post.reload.my_string # => "aloha"
post.changed?         # => false
```

### Encrypt values outside a model

```ruby
ciphertext = Enkrip.encrypt('hello world', purpose: :example)

Enkrip.decrypt(ciphertext, purpose: :example) # => "hello world"
Enkrip.decrypt(ciphertext, purpose: :other)   # raises Enkrip::DecryptionError
Enkrip.decrypt(ciphertext)                    # raises Enkrip::DecryptionError
```

`Enkrip.encrypt` accepts any value that JSON can represent, except `nil`.

## Errors

* `Enkrip::ConfigurationError`: Enkrip is not configured, or the secret or the salt is too short.
* `Enkrip::DecryptionError`: the ciphertext is invalid, the key is wrong, or the purpose does not match. Enkrip never returns `nil` for a value that it cannot decrypt, so a wrong key cannot replace stored data with `nil`.

## Limitations

* You cannot query an encrypted column with `where(my_string: 'aloha')`. Each encryption uses a random nonce, so the same value gives a different ciphertext every time.
* Enkrip has no key rotation. If you change the secret or the salt, Enkrip cannot read the existing data.
* Enkrip 1.0 cannot read data that Enkrip 0.1.x wrote, and Enkrip 0.1.x cannot read data that Enkrip 1.0 wrote.

## License

Enkrip is released under the [MIT License](https://opensource.org/licenses/MIT).
