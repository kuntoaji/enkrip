# frozen_string_literal: true

require 'minitest/autorun'
require 'securerandom'
require_relative '../lib/enkrip'

Enkrip.configure(secret: SecureRandom.hex(32), salt: SecureRandom.hex(16))

ActiveRecord::Base.establish_connection adapter: 'sqlite3', database: ':memory:'
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table :example_models, force: true do |t|
    t.text :my_string
    t.text :my_numeric
    t.text :my_decimal
  end
end

class ExampleModel < ActiveRecord::Base
  include Enkrip::Model

  enkrip :my_string, purpose: :example
  enkrip :my_numeric, type: :integer, purpose: :example
  enkrip :my_decimal, type: :decimal, precision: 10, scale: 2

  validates :my_numeric, numericality: { greater_than: 0 }
  validates :my_string, presence: true
end
