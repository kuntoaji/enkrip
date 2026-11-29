# frozen_string_literal: true

require_relative 'lib/enkrip/version'

Gem::Specification.new do |spec|
  spec.name        = 'enkrip'
  spec.version     = Enkrip::VERSION
  spec.summary     = 'Encrypt and decrypt Active Record attributes with ActiveSupport::MessageEncryptor'
  spec.description = 'Enkrip encrypts Active Record attributes with AES-256-GCM through a custom attribute type. ' \
                     'It works with Active Model validations and dirty tracking.'
  spec.author      = 'Kunto Aji Kristianto'
  spec.email       = 'kuntoaji@kaklabs.com'
  spec.homepage    = 'https://github.com/kuntoaji/enkrip'
  spec.license     = 'MIT'

  spec.required_ruby_version = '>= 3.2'

  spec.files = Dir['lib/**/*.rb'] + %w[README.md CHANGELOG.md MIGRATION.md LICENSE.txt]

  spec.metadata = {
    'source_code_uri' => spec.homepage,
    'changelog_uri' => "#{spec.homepage}/blob/master/CHANGELOG.md",
    'rubygems_mfa_required' => 'true'
  }

  spec.add_dependency 'activerecord', '>= 8.0', '< 9'
end
