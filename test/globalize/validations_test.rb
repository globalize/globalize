require File.expand_path('../../test_helper', __FILE__)

class ValidationsTest < Minitest::Spec
  after(:each) do
    Validatee.reset_callbacks(:validate)
    ScopedValidatee.reset_callbacks(:validate)
  end

  # TODO
  #
  # it "a record with valid values on non-default locale validates" do
  #   assert Post.create(:title => 'foo', :locale => :de).valid?
  # end

  describe '#update' do
    it 'succeeds with valid values' do
      post = Post.create(:title => 'foo')
      post.update(:title => 'baz')
      assert post.valid?
      assert_equal 'baz', Post.first.title
    end

    it 'fails with invalid values' do
      post = Post.create(:title => 'foo')
      assert !post.update(:title => '')
      assert !post.valid?
      assert !post.reload.attributes['title'].nil?
      assert_equal 'foo', post.title
    end
  end

  describe '.validates_presence_of' do
    it "validates if translated attribute is present" do
      Validatee.class_eval { validates_presence_of :string }
      assert !Validatee.new.valid?
      assert Validatee.new(:string => 'foo').valid?
    end
  end

  describe '.validates_confirmation_of' do
    it 'validates if confirmation matches value of translated attribute' do
      Validatee.class_eval { validates_confirmation_of :string }
      assert !Validatee.new(:string => 'foo', :string_confirmation => 'bar').valid?
      assert Validatee.new(:string => 'foo', :string_confirmation => 'foo').valid?
    end
  end

  describe '.validates_acceptance_of' do
    it 'validates if translated attribute is accepted value' do
      Validatee.class_eval { validates_acceptance_of :string, :accept => '1' }
      assert !Validatee.new(:string => '0').valid?
      assert Validatee.new(:string => '1').valid?
    end
  end

  describe '.validates_length_of (:is)' do
    it 'validates for translated attribute with matching length' do
      Validatee.class_eval { validates_length_of :string, :is => 1 }
      assert !Validatee.new(:string => 'aa').valid?
      assert Validatee.new(:string => 'a').valid?
    end
  end

  describe '.validates_format_of' do
    it 'validates if translated attribute has correct format' do
      Validatee.class_eval { validates_format_of :string, :with => /\A\d+\z/ }
      assert !Validatee.new(:string => 'a').valid?
      assert Validatee.new(:string => '1').valid?
    end
  end

  describe '.validates_inclusion_of' do
    it "validates if translated attribute is included in array" do
      Validatee.class_eval { validates_inclusion_of :string, :in => %w(a) }
      assert !Validatee.new(:string => 'b').valid?
      assert Validatee.new(:string => 'a').valid?
    end
  end

  describe '.validates_exclusion_of' do
    it 'validates if translated attribute is not in array' do
      Validatee.class_eval { validates_exclusion_of :string, :in => %w(b) }
      assert !Validatee.new(:string => 'b').valid?
      assert Validatee.new(:string => 'a').valid?
    end
  end

  describe '.validates_numericality_of' do
    it 'validates if translated attribute is numerical' do
      Validatee.class_eval { validates_numericality_of :string }
      assert !Validatee.new(:string => 'a').valid?
      assert Validatee.new(:string => '1').valid?
    end
  end

  describe '.validates_uniqueness_of' do
    it 'validates if translated attribute is unique' do
      Validatee.class_eval { validates_uniqueness_of :string }
      # make sure Validatee and Validatee::Translation table ids are not the same (for tests)
      10.times { Validatee::Translation.create :locale => "en" }
      validatee = Validatee.create!(:string => 'a')

      #create
      assert !Validatee.new(:string => 'a').valid?
      assert Validatee.new(:string => 'b').valid?
      Globalize.with_locale(:de) {
        assert Validatee.new(:string => 'a').valid?,
        "Validate with string 'a' was incorrectly considered invalid #{Validatee.first.attributes.inspect}"
      }

      # update
      Validatee.create!(:string => 'b')
      assert validatee.update(:string => 'a')
      assert !validatee.update(:string => 'b')
      # The rejected value is still held for :en, and is validated with any other locale.
      Globalize.with_locale(:de) { assert !validatee.update(:string => 'b') }
      validatee.reload
      Globalize.with_locale(:de) { assert validatee.update(:string => 'b') }
    end

    it 'validates uniqueness correctly with nested model' do
      # nested model (to check for this: https://github.com/resolve/refinerycms/pull/1486 )
      Nested::NestedValidatee.class_eval { validates_uniqueness_of :string }
      nested_validatee = Nested::NestedValidatee.create!(:string => 'a')
      Nested::NestedValidatee.create!(:string => 'b')
      assert nested_validatee.update(:string => 'a')
      assert !nested_validatee.update(:string => 'b')
    end

    it 'accepts :scope option' do
      # uniqueness validation on translated attribute with scope
      ScopedValidatee.class_eval { validates_uniqueness_of :string, :scope => [:integer,:scope_string] }
      ScopedValidatee.create!(:string => 'c', :integer => 1, :scope_string => 'd')

      assert !ScopedValidatee.new(:string => 'c', :integer => 1, :scope_string => 'd').valid?

      assert ScopedValidatee.new(:string => 'c', :integer => 1, :scope_string => 'a').valid?
      assert ScopedValidatee.new(:string => 'c', :integer => 1).valid?
      assert ScopedValidatee.new(:string => 'c', :integer => 0, :scope_string => 'd').valid?
      assert ScopedValidatee.new(:string => 'c', :scope_string => 'd').valid?
      assert ScopedValidatee.new(:string => 'c', :integer => 0, :scope_string => 'a').valid?

      # check to make sure standard uniqueness validation still works
      ScopedValidatee.class_eval { validates_uniqueness_of :another_integer }
      ScopedValidatee.create!(:string => 'abc', :another_integer => 1)

      assert !ScopedValidatee.new(:another_integer => 1).valid?
      assert ScopedValidatee.new(:another_integer => 0).valid?
    end

    it 'accepts :conditions option' do
      ScopedValidatee.class_eval { validates_uniqueness_of :string, :conditions => -> { where(:scope_string => 'd') } }
      ScopedValidatee.create!(:string => 'c', :scope_string => 'a')
      assert ScopedValidatee.new(:string => 'c').valid?

      ScopedValidatee.create!(:string => 'c', :scope_string => 'd')
      assert !ScopedValidatee.new(:string => 'c').valid?
    end

    it 'accepts :conditions option based on the record' do
      ScopedValidatee.class_eval { validates_uniqueness_of :string, :conditions => ->(record) { where(:scope_string => record.scope_string) } }
      ScopedValidatee.create!(:string => 'c', :scope_string => 'd')

      assert !ScopedValidatee.new(:string => 'c', :scope_string => 'd').valid?
      assert ScopedValidatee.new(:string => 'c', :scope_string => 'a').valid?
    end
  end

  describe 'values for another locale' do
    it 'validates a value assigned with a locale' do
      Validatee.class_eval { validates_format_of :string, with: /\A\d+\z/, allow_nil: true }
      validatee = Validatee.new(string: 'a', locale: :de)
      assert !validatee.valid?
      assert_equal [:string], validatee.errors.map(&:attribute)
      assert !validatee.save
      assert Validatee.new(string: '1', locale: :de).save
    end

    it 'validates values assigned with the translations writer' do
      Validatee.class_eval { validates_length_of :string, maximum: 2 }
      assert !Validatee.new(string_translations: { en: 'a', de: 'aaa' }).valid?
      assert Validatee.new(string_translations: { en: 'a', de: 'aa' }).valid?
    end

    it 'validates a value written with a locale' do
      Validatee.class_eval { validates_length_of :string, maximum: 2 }
      validatee = Validatee.new
      validatee.write_attribute(:string, 'aaa', locale: :de)
      assert !validatee.valid?
    end

    it 'validates when updating a record' do
      Validatee.class_eval { validates_length_of :string, maximum: 2 }
      validatee = Validatee.create!(string: 'a')
      assert !validatee.update(string: 'aaa', locale: :de)
      assert_nil Validatee.find(validatee.id).string(:de)
      assert validatee.update(string: 'aa', locale: :de)
    end

    it 'validates uniqueness in the locale of the value' do
      Validatee.class_eval { validates_uniqueness_of :string }
      Globalize.with_locale(:de) { Validatee.create!(string: 'a') }
      assert !Validatee.new(string: 'a', locale: :de).valid?
      assert Validatee.new(string: 'a', locale: :fr).valid?
    end

    it 'still validates the current locale' do
      Validatee.class_eval { validates_presence_of :string }
      assert !Validatee.new(string: 'a', locale: :de).valid?
      assert Validatee.new(string_translations: { en: 'a', de: 'a' }).valid?
    end

    it 'adds each error once' do
      ScopedValidatee.class_eval do
        validates_presence_of :integer
        validates_presence_of :string
      end
      validatee = ScopedValidatee.new(string_translations: { de: '', fr: '' })
      assert !validatee.valid?
      assert_equal [:integer, :string], validatee.errors.map(&:attribute)
      assert_equal 2, validatee.errors.full_messages.size
    end

    it 'uses the validation context' do
      Validatee.class_eval { validates_length_of :string, maximum: 2, on: :publish }
      validatee = Validatee.new(string: 'aaa', locale: :de)
      assert validatee.valid?
      assert !validatee.valid?(:publish)
    end

    it 'can be skipped with validate: false' do
      Validatee.class_eval { validates_length_of :string, maximum: 2 }
      assert Validatee.new(string: 'aaa', locale: :de).save(validate: false)
    end

    it 'restores the current locale' do
      Validatee.class_eval { validates_length_of :string, maximum: 2 }
      Validatee.new(string: 'aaa', locale: :de).valid?
      assert_equal :en, Globalize.locale
    end
  end

  # describe ".validates_associated" do
  # end
end
