require File.expand_path('../../test_helper', __FILE__)

class GroupTest < Minitest::Spec
  describe 'group and select without fallbacks' do
    before(:each) do
      with_locale(:en) { @first = Product.create!(name: 'first') }
      with_locale(:it) { @first.update!(name: 'primo') }
      with_locale(:en) { Product.create!(name: 'second') }
    end

    it "joins the translations table under its own name, so SQL can refer to it" do
      like_first = "product_translations.name LIKE 'fir%'"

      assert_equal({ 'first' => 1 }, Product.group(:name).where(like_first).count)
      assert_equal %w(first), Product.select(:name).where(like_first).map(&:name)
    end

    it "preloads the translations of the records it selects" do
      assert Product.select(:id, :name).all? { |product| product.translations.loaded? }
    end

    it "counts a relation that selects columns as well as ordering by a translated one" do
      assert_equal 2, Product.order(:name).select(:id).count
      assert_equal 2, Product.order(:name).select(:name).count
    end

    it "counts groups in order" do
      assert_equal({ 'first' => 1, 'second' => 1 }, Product.group(:name).order(:name).count)
    end
  end

  describe 'group and select with fallbacks' do
    before(:each) do
      @previous_backend = I18n.backend
      I18n.pretend_fallbacks
      I18n.backend = BackendWithFallbacks.new

      I18n.locale = :en
      I18n.fallbacks = ::I18n::Locale::Fallbacks.new
      I18n.fallbacks.map('en' => ['it'])

      @first_product = with_locale(:en) { Product.create!(name: 'first') }
      with_locale(:it) { @first_product.update!(name: 'primo') }
      @second_product = with_locale(:it) { Product.create!(name: 'secondo') }
    end

    after(:each) do
      I18n.fallbacks.clear
      I18n.hide_fallbacks
      I18n.backend = @previous_backend
    end

    it "counts each record once, under the translation it shows" do
      assert_equal({ 'first' => 1, 'secondo' => 1 }, Product.group(:name).count)
    end

    it "selects each record's translation once" do
      assert_equal %w(first secondo), Product.select(:name).map(&:name).sort
      assert_equal 2, Product.select(:name).count
    end

    it "preloads the translations of the records it selects" do
      assert Product.select(:id, :name).all? { |product| product.translations.loaded? }
    end

    it "groups and selects a translated column together" do
      assert_equal %w(first secondo), Product.select(:name).group(:name).map(&:name).sort
      assert_equal %w(first secondo), Product.group(:name).select(:name).map(&:name).sort
      assert_equal({ 'first' => 1, 'secondo' => 1 }, Product.select(:name).group(:name).count)
    end

    it "leaves out records without a translation in any fallback locale" do
      with_locale(:fr) { Product.create!(name: 'premier') }

      assert_equal({ 'first' => 1, 'secondo' => 1 }, Product.group(:name).count)
    end

    it "falls back past blank translations when the model does" do
      blank = with_locale(:en) { Task.create!(name: '') }
      with_locale(:it) { blank.update!(name: 'aaa') }
      with_locale(:en) { Task.create!(name: 'aaa') }

      assert_equal({ 'aaa' => 2 }, Task.group(:name).count)
    end

    it "groups by a typed translated column as its type" do
      with_locale(:it) { Post.create!(title: 'titolo', published: true) }

      assert_equal({ true => 1 }, Post.group(:published).count)
    end

    it "filters groups on the translation each record shows" do
      assert_equal({ 'first' => 1 }, Product.group(:name).having(name: 'first').count)
      assert_equal({}, Product.group(:name).having(name: 'primo').count)
      assert_equal({ 'first' => 1, 'secondo' => 1 }, Product.group(:name).having(name: %w(first secondo)).count)
    end

    it "filters groups in the same way when having comes before group" do
      with_locale(:it) { @first_product.update!(name: 'primo') }

      assert_equal({ 'first' => 1 }, Product.having(name: 'first').group(:name).count)
      assert_equal({}, Product.having(name: 'primo').group(:name).count)
      assert_equal({ 'first' => 1 }, Product.having(name: 'first').group(:name).order(:name).count)
    end

    it "filters groups on the values that where accepts" do
      unnamed = with_locale(:en) { Product.create!(name: nil) }
      groups = Product.group(:name)

      assert_equal({ 'first' => 1, nil => 1 }, groups.having(name: ['first', nil]).count)
      assert_equal({ nil => 1 }, groups.having(name: nil).count)
      assert_equal({ 'first' => 1, 'secondo' => 1 }, groups.having(name: Set['first', 'secondo']).count)
      assert_equal({ 'first' => 1 }, groups.having(name: 'a'..'g').count)
      assert_equal({}, groups.having(name: []).count)
      assert_equal({ 'first' => 1 }, groups.having(name: Product::Translation.where(name: 'first').select(:name)).count)
      assert_equal 3, Product.where(id: [@first_product, @second_product, unnamed]).count
    end

    it "builds records from a relation with filtered groups" do
      ['first', ['first', 'secondo'], nil].each do |name|
        groups = Product.group(:name).having(name:)

        assert_nil groups.new.name
        assert_nil groups.scoping { Product.new }.name
        assert_empty groups.where_values_hash
      end
    end

    it "casts the values groups are filtered on to the column's type" do
      with_locale(:it) { Post.create!(title: 'titolo', published: true) }

      assert_equal({ true => 1 }, Post.group(:published).having(published: '1').count)
      assert_equal({ true => 1 }, Post.group(:published).having(published: %w(1 0)).count)
    end

    it "calculates a translated column from the translation each record shows" do
      with_locale(:it) { @first_product.update!(name: 'zzz') }

      assert_equal({ 'first' => 1, 'secondo' => 1 }, Product.group(:name).count(:name))
      assert_equal 2, Product.count(:name)
      assert_equal 'secondo', Product.maximum(:name)
      assert_equal 1, Product.order(:name).limit(1).count(:name)
    end

    it "counts a relation that selects columns as well as ordering or selecting a translated one" do
      assert_equal 2, Product.order(:name).select(:id).count
      assert_equal 2, Product.order(:name).select(:name).count
      assert_equal 2, Product.select(:id, :name).count
      assert_equal 1, Product.where(name: 'first').select(:id, :name).count
    end

    it "filters groups on a translated column without HAVING, which MySQL only accepts for selected or grouped columns" do
      refute_match(/HAVING/, Product.group(:name).having(name: 'first').to_sql)
      assert_match(/HAVING/, Product.group(:name).having('COUNT(*) > 0').to_sql)
      assert_equal({}, Product.group(:name).having(name: 'first').having('COUNT(*) > 1').count)
    end

    it "groups a query that also filters on a translated column by the translation each record shows" do
      assert_equal({ 'first' => 1 }, Product.where(name: 'first').group(:name).count)
      assert_equal({ 'first' => 1 }, Product.where(name: 'primo').group(:name).count)
    end

    it "counts and selects each record once when filtered by a condition several of its translations match" do
      filtered = Product.where(name: %w(first primo secondo))

      assert_equal({ 'first' => 1, 'secondo' => 1 }, filtered.group(:name).count)
      assert_equal({ 'first' => 1, 'secondo' => 1 }, filtered.group(:name).order(:name).count)
      assert_equal({ 'first' => 1 }, filtered.group(:name).having(name: 'first').count)
      assert_equal %w(first secondo), filtered.select(:name).map(&:name).sort
      assert_equal %w(first secondo), filtered.select(:name).order(:name).map(&:name)
    end

    it "groups by the translations joined with with_translations" do
      assert_equal({ 'primo' => 1, 'secondo' => 1 }, Product.with_translations(:it).group(:name).count)
    end

    it "doesn't change the relation it groups or selects from" do
      relation = Product.all
      relation.group(:name)
      relation.select(:name)

      assert_empty relation.joins_values
      assert_empty relation.group_values
      assert_empty relation.select_values
    end
  end
end
