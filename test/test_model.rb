# frozen_string_literal: true

require 'test_helper'

class TestModel < Minitest::Test
  def setup
    ExampleModel.delete_all
  end

  def test_validations
    model = ExampleModel.new(my_string: '', my_numeric: 0)

    refute_predicate model, :valid?
    assert_equal ['My numeric must be greater than 0', "My string can't be blank"], model.errors.full_messages.sort
  end

  def test_stores_ciphertext_and_reads_plaintext
    model = ExampleModel.create!(my_string: 'my example string', my_numeric: 1, my_decimal: '12.34')
    stored = raw_row(model)

    refute_includes stored['my_string'], 'my example string'
    assert_equal 'my example string', Enkrip.decrypt(stored['my_string'], purpose: :example)
    assert_equal 1, Enkrip.decrypt(stored['my_numeric'], purpose: :example)
    assert_equal '12.34', Enkrip.decrypt(stored['my_decimal'])

    model.reload

    assert_equal 'my example string', model.my_string
    assert_equal 1, model.my_numeric
    assert_equal BigDecimal('12.34'), model.my_decimal
  end

  def test_casts_user_input_with_the_subtype
    model = ExampleModel.new(my_numeric: '7', my_decimal: '1.239')

    assert_equal 7, model.my_numeric
    assert_equal BigDecimal('1.24'), model.my_decimal
    assert_equal :integer, ExampleModel.type_for_attribute(:my_numeric).type
  end

  def test_nil_is_stored_as_null
    model = ExampleModel.create!(my_string: 'value', my_numeric: 1, my_decimal: nil)

    assert_nil raw_row(model)['my_decimal']
    assert_nil model.reload.my_decimal
  end

  def test_empty_string_is_encrypted
    model = ExampleModel.new(my_string: '', my_numeric: 1)
    model.save!(validate: false)
    stored = raw_row(model)['my_string']

    refute_empty stored
    assert_equal '', Enkrip.decrypt(stored, purpose: :example)
    assert_equal '', model.reload.my_string
  end

  def test_loaded_record_is_not_dirty
    id = ExampleModel.create!(my_string: 'value', my_numeric: 1).id
    model = ExampleModel.find(id)

    refute_predicate model, :changed?
    assert_empty model.changes
  end

  def test_in_place_change_is_detected
    model = ExampleModel.find(ExampleModel.create!(my_string: 'value', my_numeric: 1).id)
    model.my_string << ' changed'

    assert_predicate model, :my_string_changed?
    model.save!

    assert_equal 'value changed', model.reload.my_string
  end

  def test_save_without_changes_keeps_ciphertext
    model = ExampleModel.create!(my_string: 'value', my_numeric: 1)
    before = raw_row(model)
    ExampleModel.find(model.id).save!

    assert_equal before, raw_row(model)
  end

  def test_failed_save_keeps_plaintext_in_memory
    model = ExampleModel.new(my_string: 'secret value', my_numeric: 0)

    refute model.save
    assert_equal 'secret value', model.my_string
    assert_equal 0, model.my_numeric
  end

  def test_validations_pass_on_loaded_record
    model = ExampleModel.find(ExampleModel.create!(my_string: 'value', my_numeric: 5).id)

    assert_predicate model, :valid?
  end

  def test_update_columns_stores_ciphertext
    model = ExampleModel.create!(my_string: 'value', my_numeric: 1)
    model.update_columns(my_string: 'updated')

    assert_equal 'updated', Enkrip.decrypt(raw_row(model)['my_string'], purpose: :example)
    assert_equal 'updated', model.reload.my_string
  end

  def test_insert_all_stores_ciphertext
    ExampleModel.insert_all([{ my_string: 'bulk', my_numeric: 3 }])
    model = ExampleModel.last

    assert_equal 'bulk', Enkrip.decrypt(raw_row(model)['my_string'], purpose: :example)
    assert_equal 3, model.my_numeric
  end

  def test_wrong_purpose_raises_on_read
    model = ExampleModel.create!(my_string: 'value', my_numeric: 1)
    # update_all would encrypt the value again through the attribute type, so write raw SQL.
    ActiveRecord::Base.connection.update(
      ActiveRecord::Base.sanitize_sql(
        ['UPDATE example_models SET my_string = ? WHERE id = ?', Enkrip.encrypt('value', purpose: :other), model.id]
      )
    )

    assert_raises(Enkrip::DecryptionError) { ExampleModel.find(model.id).my_string }
  end

  def test_enkrip_without_names_raises
    assert_raises(ArgumentError) { Class.new(ActiveRecord::Base) { include Enkrip::Model }.enkrip }
  end

  private

  def raw_row(model)
    sql = 'SELECT my_string, my_numeric, my_decimal FROM example_models WHERE id = ?'
    ActiveRecord::Base.connection.select_one(ActiveRecord::Base.sanitize_sql([sql, model.id]))
  end
end
