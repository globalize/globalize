require File.expand_path('../../test_helper', __FILE__)

class CompositeForeignKeyTest < Minitest::Spec
  def define_model(&block)
    Class.new(ActiveRecord::Base) do
      self.table_name = 'store_categories'

      def self.name
        'StoreCategory'
      end

      class_eval(&block)
    end
  end

  it 'writes every foreign key column' do
    category = StoreCategory.create!(store_id: 7, name: 'Shoes')

    assert_equal [[7, category.id, 'en', 'Shoes']],
      StoreCategory::Translation.pluck(:store_id, :store_category_id, :locale, :name)
  end

  it 'reads translations through every foreign key column' do
    category = StoreCategory.create!(store_id: 7, name: 'Shoes')
    StoreCategory::Translation.create!(store_id: 8, store_category_id: category.id, locale: 'de', name: 'Andere')

    assert_equal 'Shoes', StoreCategory.find_by(id: category.id).name
    assert_equal ['Shoes'], StoreCategory.includes(:translations).map(&:name)
    assert_equal ['Shoes'], StoreCategory.with_translations('en').map(&:name)
    assert_equal [:en], category.reload.translations.map(&:locale)
  end

  it 'writes translations in another locale' do
    category = StoreCategory.create!(store_id: 7, name: 'Shoes')
    Globalize.with_locale(:de) { category.update!(name: 'Schuhe') }

    assert_equal [['en', 'Shoes', 7], ['de', 'Schuhe', 7]],
      StoreCategory::Translation.order(:id).pluck(:locale, :name, :store_id)
  end

  it 'validates uniqueness within a scope, ignoring the record itself' do
    category = StoreCategory.create!(store_id: 7, name: 'Shoes')

    assert category.valid?
    refute StoreCategory.new(store_id: 7, name: 'Shoes').valid?
    assert StoreCategory.new(store_id: 8, name: 'Shoes').valid?
  end

  it 'validates uniqueness against the saved foreign key when it changes' do
    category = UnscopedStoreCategory.create!(store_id: 7, name: 'Shoes')
    category.store_id = 8

    assert category.valid?
  end

  it 'orders by a translation joined through every foreign key column' do
    StoreCategory.create!(store_id: 7, name: 'Shoes')
    StoreCategory.create!(store_id: 8, name: 'Hats')

    assert_equal %w(Hats Shoes), StoreCategory.order(:name).map(&:name)
    assert_equal %w(Hats Shoes), StoreCategory.order(:name).pluck(:name)
  end

  it 'destroys the translations with the record' do
    StoreCategory.create!(store_id: 7, name: 'Shoes').destroy!

    assert_equal 0, StoreCategory::Translation.count
  end

  it 'needs a foreign key column for each query constraint' do
    error = assert_raises(ArgumentError) do
      define_model do
        query_constraints :store_id, :id
        translates :name
      end
    end

    assert_includes error.message, 'foreign_key: [:store_id, :store_category_id]'
  end

  it 'checks the foreign key when query constraints are declared after translates' do
    assert_raises(ArgumentError) do
      define_model do
        translates :name
        query_constraints :store_id, :id
      end
    end
  end

  it 'needs as many foreign key columns as query constraints' do
    assert_raises(ArgumentError) do
      define_model do
        query_constraints :store_id, :id
        translates :name, foreign_key: [:store_category_id]
      end
    end
  end

  it 'needs query constraints for a composite foreign key' do
    error = assert_raises(ArgumentError) { MismatchedStoreCategory.create!(store_id: 7, name: 'Shoes') }
    assert_includes error.message, 'needs query constraints with a column for each of its translations\' foreign key columns (store_id, store_category_id)'
  end
end
