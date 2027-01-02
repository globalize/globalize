# encoding: utf-8

require File.expand_path('../../test_helper', __FILE__)

class AttributesTest < Minitest::Spec

  describe '#set_translations' do
    it 'sets multiple translations at once' do
      post = Post.create(:title => 'title', :content => 'content', :locale => :en)
      post.update(:title => 'Titel', :content => 'Inhalt', :locale => :de)

      post.set_translations(
        :en => { :title => 'updated title', :content => 'updated content' },
        :de => { :title => 'geänderter Titel', :content => 'geänderter Inhalt' }
      )
      post.reload

      assert_translated post, :en, [:title, :content], ['updated title', 'updated content']
      assert_translated post, :de, [:title, :content], ['geänderter Titel', 'geänderter Inhalt']
    end

    it 'does not touch existing translations for other locales' do
      post = Post.create(:title => 'title', :content => 'content', :locale => :en)
      post.update(:title => 'Titel', :content => 'Inhalt', :locale => :de)

      post.set_translations(:en => { :title => 'updated title', :content => 'updated content' })
      post.reload

      assert_translated post, :en, [:title, :content], ['updated title', 'updated content']
      assert_translated post, :de, [:title, :content], ['Titel', 'Inhalt']
    end

    it 'overrides current translations for unsaved entries' do
      post = Post.new(:title => 'title', :content => 'content', :locale => :en)
      post.set_translations(
        :en => {:title => "updated title"}
      )
      assert_translated post, :en, [:title], ['updated title']
    end

    it 'overrides current translations for saved entries' do
      post = Post.create(:title => 'title', :content => 'content', :locale => :en)
      post.set_translations(
        :en => {:title => "updated title"}
      )
      assert_translated post, :en, [:title], ['updated title']
    end

    it 'does not touch existing translations for other attributes' do
      post = Post.create(:title => 'title', :content => 'content', :locale => :en)
      post.update(:title => 'Titel', :content => 'Inhalt', :locale => :de)

      post.set_translations(
        :en => { :title => "updated title" },
        :de => { :content => "geänderter Inhalt" }
      )
      post.reload

      assert_translated post, :en, [:title, :content], ['updated title', 'content']
      assert_translated post, :de, [:title, :content], ['Titel', 'geänderter Inhalt']
    end

    it 'raises ::NoMethodError on unknown attributes' do
      post = Post.create(:title => 'title', :content => 'content', :locale => :en)
      post.update(:title => 'Titel', :content => 'Inhalt', :locale => :de)

      assert_raises(NoMethodError, 'unknown attribute: does_not_exist') do
        post.set_translations(:de => { :does_not_exist => 'should raise' })
      end
    end

    describe 'with validations' do
      after(:each) { Validatee.reset_callbacks(:validate) }

      before(:each) { Validatee.class_eval { validates_length_of :string, maximum: 2 } }

      it 'saves valid translations of a saved record' do
        validatee = Validatee.create!(string: 'a')

        assert_equal true, validatee.set_translations(en: { string: 'b' }, de: { string: 'c' })
        assert_translated Validatee.find(validatee.id), :en, :string, 'b'
        assert_translated Validatee.find(validatee.id), :de, :string, 'c'
      end

      it 'does not save an invalid translation of a saved record' do
        validatee = Validatee.create!(string: 'a')

        assert_equal false, validatee.set_translations(en: { string: 'aaa' })
        assert_equal [:string], validatee.errors.map(&:attribute)
        assert_translated Validatee.find(validatee.id), :en, :string, 'a'
      end

      it 'does not save an invalid translation for another locale' do
        validatee = Validatee.create!(string: 'a')

        assert_equal false, validatee.set_translations(de: { string: 'aaa' })
        assert_nil Validatee.find(validatee.id).string(:de)
      end

      it 'saves none of the translations when one is invalid' do
        validatee = Validatee.create!(string: 'a')

        assert_equal false, validatee.set_translations(en: { string: 'b' }, de: { string: 'aaa' })
        assert_translated Validatee.find(validatee.id), :en, :string, 'a'
      end

      it 'saves none of the translations when one fails to save' do
        validatee = Validatee.create!(string: 'a')
        validatee.translation_for(:de).define_singleton_method(:save) { |*| false }

        assert_equal false, validatee.set_translations(en: { string: 'b' }, de: { string: 'c' })
        assert_translated Validatee.find(validatee.id), :en, :string, 'a'
      end

      it 'validates the translations set on a new record' do
        validatee = Validatee.new(string: 'a')

        assert_equal true, validatee.set_translations(de: { string: 'aaa' })
        assert !validatee.valid?
        assert_equal true, validatee.set_translations(de: { string: 'aa' })
        assert validatee.valid?
      end

      it 'does not validate a locale whose translation was only read' do
        Validatee.class_eval { validates_presence_of :string }
        validatee = Validatee.create!(string: 'a')
        validatee.translation_for(:de)

        assert validatee.valid?
      end
    end
  end
end
