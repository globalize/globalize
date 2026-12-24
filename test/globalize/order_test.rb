# encoding: utf-8
require File.expand_path('../../test_helper', __FILE__)

class OrderTest < Minitest::Spec
  describe 'without fallbacks' do
    before(:each) do
      with_locale(:en) { @second = Product.create!(name: 'second') }
      with_locale(:en) { @first = Product.create!(name: 'first') }
      with_locale(:it) { @first.update!(name: 'primo') }
    end

    it "preloads the translations of the records it returns" do
      assert Product.order(:name).all? { |product| product.translations.loaded? }
    end

    it "joins the translations table under its own name, so SQL can refer to it" do
      like_first = "product_translations.name LIKE 'fir%'"

      assert_equal [@first], Product.order(:name).where(like_first).to_a
      assert_equal %w(first), Product.where(like_first).pluck(:name)
    end

    it "counts an ordered relation" do
      assert_equal 2, Product.order(:name).count
      assert_equal 1, Product.where(name: 'first').order(:name).count
    end

    it "counts batches of an ordered relation" do
      counts = []
      Product.order(:name).in_batches(of: 1) { |batch| counts << batch.count }

      assert_equal [1, 1], counts
    end

    it "returns each record once when translations are also joined" do
      assert_equal [@first, @second], Product.order(:name).joins(:translations).to_a
    end

    it "reads translations when strict loading" do
      assert_equal %w(first second), Product.order(:name).strict_loading.map(&:name)
    end

    it "doesn't change the relation it orders" do
      relation = Product.all
      relation.order(:name)

      assert_empty relation.joins_values
      assert_empty relation.select_values
    end
  end

  describe 'order with fallbacks' do
    before(:each) do
      @previous_backend = I18n.backend
      I18n.pretend_fallbacks
      I18n.backend = BackendWithFallbacks.new

      I18n.locale = :en
      I18n.fallbacks = ::I18n::Locale::Fallbacks.new
      I18n.fallbacks.map('en' => [ 'it' ])

      @first_product = with_locale(:en) { Product.create(:name => 'first') }
      @second_product = with_locale(:it) { Product.create(:name => 'secondo') }
    end

    after(:each) do
      I18n.fallbacks.clear
      I18n.hide_fallbacks
      I18n.backend = @previous_backend
    end

    it "should sort ascendand with a Symbol translated column" do
      assert_equal %w(first secondo), Product.order(:name).map(&:name)
    end

    it "should sort ascendand with a Symbol translated column with a preset selection" do
      assert_equal %w(first secondo), Product.select(:id).order(:name).map(&:name)
    end

    it "should sort ascendand with a Hash translated column" do
      assert_equal %w(first secondo), Product.order({:name => :asc}).map(&:name)
    end

    it "should sort descendand with a Hash translated column" do
      assert_equal %w(secondo first), Product.order({:name => :desc}).map(&:name)
    end

    it "should sort ascendand with a Hash translated column with a preset selection" do
      assert_equal %w(first secondo), Product.select(:id).order({:name => :asc}).map(&:name)
    end

    it "should sort descendand with a Hash translated column with a preset selection" do
      assert_equal %w(secondo first), Product.select(:id).order({:name => :desc}).map(&:name)
    end

    it "should not return products with ID from translations table" do
      with_locale(:fr) { @first_product.update(name: 'premier') }
      premier_product = with_locale(:fr) { Product.order(name: :asc).first }
      assert_equal @first_product.name, premier_product.name, 'products should be the same record as shown by their default name'
      assert_equal @first_product, premier_product, 'returned product records should have the same ID from the products table'
    end

    it "returns each record once when it has a translation in more than one fallback locale" do
      with_locale(:it) { @first_product.update!(name: 'primo') }

      assert_equal [@first_product, @second_product], Product.order(:name).to_a
      assert_equal [@second_product, @first_product], Product.order(name: :desc).to_a
    end

    it "orders by the translation each record shows, not by any fallback's" do
      with_locale(:it) { @first_product.update!(name: 'zzz') }

      assert_equal %w(first secondo), Product.order(:name).map(&:name)
    end

    it "leaves out records without a translation in any fallback locale" do
      with_locale(:fr) { Product.create!(name: 'premier') }

      assert_equal [@first_product, @second_product], Product.order(:name).to_a
      assert_equal %w(first secondo), Product.order(:name).pluck(:name)
    end

    it "orders by a translated column alongside another ordering" do
      with_locale(:it) { @first_product.update!(name: 'primo') }

      assert_equal [@second_product, @first_product], Product.order(:name).reorder(name: :desc).to_a
      assert_equal [@first_product, @second_product], Product.order(:name, :id).to_a
    end

    it "orders a query that also filters on a translated column" do
      with_locale(:it) { @first_product.update!(name: 'primo') }

      assert_equal [@first_product], Product.where(name: 'first').order(:name).to_a
      assert_equal [@first_product], Product.order(:name).where(name: 'first').to_a
    end

    it "returns each record once when filtered by a condition several of its translations match" do
      with_locale(:it) { @first_product.update!(name: 'zzz') }
      names = %w(first zzz secondo)

      assert_equal [@first_product, @second_product], Product.where(name: names).order(:name).to_a
      assert_equal [@second_product, @first_product], Product.where(name: names).order(name: :desc).to_a
      assert_equal [@first_product, @second_product], Product.order(:name).where(name: names).to_a
      assert_equal [@first_product, @second_product], Product.where.not(name: 'other').order(:name).to_a
      assert_equal [@first_product, @second_product], Product.where(name: names).reorder(:name).to_a
      assert_equal [@first_product, @second_product], Product.all.with_translations_in_fallbacks.order(:name).to_a
      assert_equal @second_product, Product.where(name: names).order(:name).last
      assert_equal [@second_product], Product.where(name: names).order(:name).offset(1).limit(1).to_a
      assert_equal 2, Product.where(name: names).order(:name).count
    end

    it "orders and plucks the translation each record shows when filtered by another" do
      with_locale(:it) { @first_product.update!(name: 'zzz') }

      assert_equal %w(first), Product.where(name: 'zzz').order(:name).map(&:name)
      assert_equal %w(first), Product.where(name: 'zzz').pluck(:name)
      assert_equal %w(first secondo), Product.where(name: %w(first zzz secondo)).order(:name).pluck(:name)
    end

    it "returns each record once when every fallback locale is joined in any order" do
      with_locale(:it) { @first_product.update!(name: 'zzz') }

      assert_equal [@first_product, @second_product], Product.with_translations(:en, :it).order(:name).to_a
      assert_equal [@first_product, @second_product], Product.with_translations(:it, :en).order(:name).to_a
    end

    it "orders by the translations joined with with_translations" do
      with_locale(:it) { @first_product.update!(name: 'zzz') }

      assert_equal [@second_product, @first_product], Product.with_translations(:it).order(:name).to_a
      assert_equal %w(secondo zzz), Product.with_translations(:it).order(:name).pluck(:name)
    end

    it "plucks each record's translation once" do
      with_locale(:it) { @first_product.update!(name: 'primo') }

      assert_equal %w(first secondo), Product.order(:name).pluck(:name)
      assert_equal [[@first_product.id, 'first'], [@second_product.id, 'secondo']], Product.order(:id).pluck(:id, :name)
    end

    it "falls back past blank translations when the model does" do
      blank = with_locale(:en) { Task.create!(name: '') }
      with_locale(:it) { blank.update!(name: 'aaa') }
      named = with_locale(:en) { Task.create!(name: 'bbb') }

      assert_equal [blank, named], Task.order(:name).to_a
      assert_equal %w(aaa bbb), Task.order(:name).pluck(:name)
    end

    it "counts an ordered relation" do
      with_locale(:it) { @first_product.update!(name: 'primo') }

      assert_equal 2, Product.order(:name).count
      assert_equal 2, Product.distinct.order(:name).count
      assert_equal 1, Product.order(:name).limit(1).count
      assert_equal 1, Product.order(:name).where(name: 'first').count
      assert_equal 1, Product.where(name: 'first').order(:name).count
      assert_equal 2, Product.order(:name).scoping { Product.count }
    end

    it "selects the translated column under its own name" do
      product = Product.order(:name).first

      assert_empty product.attributes.keys - Product.column_names - Product.translated_attribute_names.map(&:to_s)
      assert_equal 'first', product.name
    end

    it "selects the translated column once when ordered by it twice" do
      assert_equal 2, Product.order(:name).order(name: :desc).select_values.size
    end

    it "orders by a translation in a hyphenated fallback locale" do
      I18n.fallbacks = ::I18n::Locale::Fallbacks.new
      I18n.fallbacks.map('en' => ['de-DE'])
      german = with_locale(:'de-DE') { Product.create!(name: 'aaa') }

      assert_equal [german, @first_product], Product.order(:name).to_a
      assert_equal %w(aaa first), Product.order(:name).pluck(:name)
    end

    it "orders by a translation in a locale with characters that aren't valid in a name" do
      locale = %q{en.x"; --}
      odd = with_locale(locale) { Product.create!(name: 'odd') }

      with_locale(locale) do
        assert_equal [odd], Product.order(:name).to_a
        assert_equal %w(odd), Product.order(:name).pluck(:name)
      end
    end

    it "orders by a translation in a table whose name is as long as Postgres allows" do
      first = with_locale(:en) { ModelWithLongTableName.create!(name: 'first') }
      with_locale(:it) { first.update!(name: 'primo') }
      second = with_locale(:it) { ModelWithLongTableName.create!(name: 'secondo') }

      assert_equal [first, second], ModelWithLongTableName.order(:name).to_a
      assert_equal %w(first secondo), ModelWithLongTableName.order(:name).pluck(:name)
    end

    it "plucks typed translated columns as their types" do
      published_at = Time.utc(2026, 1, 2, 3, 4, 5)
      post = with_locale(:it) { Post.create!(title: 'titolo', published: true, published_at:) }
      typed = with_locale(:it) { TypedPost.create!(code: 'abc', rating: 3) }

      assert_equal [[true, published_at]], Post.where(id: post.id).pluck(:published, :published_at)
      assert_equal [['abc', 3]], TypedPost.where(id: typed.id).pluck(:code, :rating)
    end

    it "orders and plucks typed translated columns when blank translations fall back" do
      Post.fallbacks_for_empty_translations = true
      post = with_locale(:it) { Post.create!(title: 'titolo', published: true, published_at: Time.utc(2026, 1, 2)) }

      assert_equal [post], Post.order(:published, :published_at).to_a
      assert_equal [[true, Time.utc(2026, 1, 2)]], Post.pluck(:published, :published_at)
    ensure
      Post.fallbacks_for_empty_translations = nil
    end

    it "preloads the translations of the records it returns" do
      assert Product.order(:name).all? { |product| product.translations.loaded? }
    end

    it "orders a relation built in a locale with different fallbacks" do
      with_locale(:it) { @first_product.update!(name: 'primo') }
      italian = with_locale(:it) { Product.order(:name) }
      english = Product.order(:name)

      assert_equal [@first_product, @second_product], italian.reorder(:name).to_a
      assert_equal 2, italian.order(:name).count
      with_locale(:it) do
        assert_equal [@first_product, @second_product], english.reorder(:name).to_a
        assert_equal 2, english.order(:name).count
      end
    end

    it "reads translations when strict loading" do
      assert_equal %w(first secondo), Product.order(:name).strict_loading.map(&:name)
    end

    it "doesn't change the relation it orders" do
      relation = Product.all
      relation.order(:name)

      assert_empty relation.joins_values
      assert_empty relation.select_values
    end
  end
end
