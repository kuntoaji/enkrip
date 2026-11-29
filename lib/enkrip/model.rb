# frozen_string_literal: true

module Enkrip
  # Adds the `enkrip` macro to an Active Record model.
  #
  #   class Post < ApplicationRecord
  #     include Enkrip::Model
  #
  #     enkrip :title, purpose: :post
  #     enkrip :views, type: :integer
  #   end
  module Model
    extend ActiveSupport::Concern

    class_methods do
      # Declares encrypted attributes. `type` and `options` select the subtype,
      # as in `attribute name, type, **options`. The database column must be `text`.
      def enkrip(*names, type: :string, purpose: nil, **options)
        raise ArgumentError, 'enkrip needs at least one attribute name' if names.empty?

        names.each do |name|
          attribute name, Enkrip::Type.new(subtype: ActiveRecord::Type.lookup(type, **options), purpose: purpose)
        end
      end
    end
  end
end
