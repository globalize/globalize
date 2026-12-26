ActiveRecord::Schema.define do
  create_table :authors, :force => true do |t|
    t.string :name
  end

  create_table :articles, :force => true do |t|
    t.references :author
  end

  create_table :article_translations, :force => true do |t|
    t.references :article
    t.string     :title
  end

  create_table :comments_without_translations, :force => true do |t|
    t.references :article
    t.string     :content
  end

  create_table :translations, :force => true do |t|
    t.string   :blah
  end

  create_table :translation_translations, :force => true do |t|
    t.string     :locale
    t.references :translation
    t.string     :value
  end

  create_table :blogs, :force => true do |t|
    t.string   :description
  end

  create_table :posts, :force => true do |t|
    t.references :blog
  end

  create_table :post_translations, :force => true do |t|
    t.string     :locale
    t.references :post
    t.string     :title
    t.text       :content
    t.boolean    :published
    t.datetime   :published_at
    t.references :media
  end

  create_table :products, :force => true do |t|
    t.timestamps :null => false
  end

  create_table :product_translations, :force => true do |t|
    t.string     :locale
    t.references :product
    t.string     :name

    if Globalize::Test::Database.native_array_support?
      t.string :array_values, :array => true, :null => false, :default => []
    end

    t.timestamps :null => false
  end

  create_table :parents, :force => true do |t|
  end

  create_table :parent_translations, :force => true do |t|
    t.string     :locale
    t.references :parent
    t.text       :content
    t.string     :type
  end

  create_table :comments, :force => true do |t|
    t.references :post
  end

  create_table :comment_translations, :force => true do |t|
    t.string     :locale
    t.references :comment
    t.string     :title
    t.text       :content
  end

  create_table :store_categories, :force => true do |t|
    t.integer :store_id
  end

  create_table :store_category_translations, :force => true do |t|
    t.integer :store_id
    t.references :store_category
    t.string :locale
    t.string :name
  end

  create_table :store_items, :force => true, :id => false do |t|
    t.integer :store_id
    t.integer :id
  end

  create_table :store_item_translations, :force => true do |t|
    t.integer :store_item_id
    t.string :locale
    t.string :name
  end

  create_table :migrateds, :force => true do |t|
    t.string :name
    t.string :untranslated
  end

  create_table :migrated_bigints, :force => true, :id => false do |t|
    # supposed to create a bigint value for id
    t.integer :id, :limit => 8, :primary_key => true
    t.string :name
    t.string :untranslated
  end

  if Globalize::Test::Database.long_table_name_support?
    # Maximum length of a table name in MySQL and PostgreSQL are 64 characters
    create_table :migrated_with_mega_ultra_super_long_model_name_with_more_then_sixty_characters, :force => true do |t|
      t.string :name
    end
  end

  create_table :migrated_jsons, :force => true do |t|
    t.json :settings
  end

  create_table :migrated_with_default_scopes, :force => true do |t|
    t.string   :name
    t.datetime :deleted_at
  end

  create_table :migrated_with_inherited_default_scopes, :force => true do |t|
    t.string   :name
    t.datetime :deleted_at
  end

  create_table :two_attributes_migrateds, :force => true do |t|
    t.string :name
    t.string :untranslated
  end

  create_table :untranslateds, :force => true do |t|
    t.string :name
    t.string :locale
  end

  create_table :two_attributes_rolled_backs, :force => true do |t|
    t.string :name
    t.text   :body
  end

  create_table :two_attributes_untranslateds, :force => true do |t|
    t.string :name
    t.string :body
  end

  create_table :validatees, :force => true do |t|
  end

  create_table :validatee_translations, :force => true do |t|
    t.references :validatee
    t.string     :locale
    t.string     :string
  end

  create_table :nested_validatees, :force => true do |t|
  end

  create_table :nested_validatee_translations, :force => true do |t|
    t.references :nested_validatee
    t.string     :locale
    t.string     :string
  end

  create_table :scoped_validatees, :force => true do |t|
    t.integer :integer, :another_integer
  end

  create_table :scoped_validatee_translations, :force => true do |t|
    t.references :scoped_validatee
    t.string     :locale
    t.string     :string
    t.string     :scope_string
  end

  create_table :users, :force => true do |t|
    t.string   :email
    t.datetime :created_at
  end

  create_table :user_translations, :force => true do |t|
    t.references :user
    t.string     :locale
    t.string     :name
  end

  create_table :tasks, :force => true do |t|
    t.datetime :created_at
  end

  create_table :task_translations, :force => true do |t|
    t.references :task
    t.string     :locale
    t.string     :name
  end

  create_table :UPPERCASE_TABLE_NAME, :force => true do |t|
  end

  create_table :UPPERCASE_TABLE_NAME_translations, :force => true do |t|
    t.integer :uppercase_table_name_id
    t.string  :locale
    t.string  :name
  end

  create_table :news, :force => true do |t|
  end

  create_table :news_translations, :force => true do |t|
    t.integer :news_id
    t.string  :locale
    t.string  :title
  end

  create_table :pages, :force => true do |t|
  end

  create_table :page_translations, :force => true do |t|
    t.integer :page_id
    t.string  :locale
    t.string  :title
    t.string  :body
  end

  create_table :serialized_attrs, :force => true do |t|
  end

  create_table :serialized_attr_translations, :force => true do |t|
    t.integer :serialized_attr_id
    t.string  :locale
    t.text    :meta
  end

  create_table :serialized_hashes, :force => true do |t|
  end

  create_table :serialized_hash_translations, :force => true do |t|
    t.integer :serialized_hash_id
    t.string  :locale
    t.text    :meta
  end

  create_table :medias, :force => true do |t|
  end

  create_table :media_translations, :force => true do |t|
    t.integer :media_id
    t.string  :locale
    t.string  :title
  end

  create_table :model_with_custom_table_names, :force => true do |t|
  end

  create_table :mctn_translations, :force => true do |t|
    t.references :model_with_custom_table_name
    t.string     :locale
    t.string     :name
  end

  create_table :locales, :force => true do |t|
  end

  create_table :locale_translations, :force => true do |t|
    t.integer :locale_id
    t.string  :locale
    t.string  :name
  end

  create_table :attachments, :force => true do |t|
    t.references :post
    t.string     :file_type
  end

  create_table :foo_bar_bazs, :force => true do |t|
    t.string :bumm
  end

  create_table :artworks, :force => true do |t|
  end

  create_table :artwork_translations, :force => true do |t|
    t.string     :locale
    t.references :artwork
    t.string     :title, null: false
    t.string     :subtitle, null: false
  end

  create_table :questions, :force => true do |t|
  end

  create_table :question_translations, :force => true do |t|
    t.string     :locale
    t.references :question
    t.string     :title, null: false
  end

  create_table :bad_configurations, :force => true do |t|
    t.string  :name
  end

  create_table :bad_configuration_translations, :force => true do |t|
    t.integer :bad_configuration_id
    t.string  :name
    t.string  :locale
  end

  create_table :in_progresses, :force => true do |t|
    t.string  :name
  end

  create_table :in_progress_translations, :force => true do |t|
    t.string  :locale
    t.string  :name
  end

  create_table :typed_posts, :force => true do |t|
  end

  create_table :typed_post_translations, :force => true do |t|
    t.string     :locale
    t.references :typed_post
    t.string     :title
    t.string     :rating
    t.string     :code
  end
end
