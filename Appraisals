# frozen_string_literal: true

RAILS_VERSIONS = %w[
  8.0.0
  8.1.0
]

RAILS_VERSIONS.each do |version|
  appraise "rails_#{version}" do
    gem 'activemodel', "~> #{version}"
    gem 'activerecord', "~> #{version}"

    gem 'sqlite3', '~> 2.2'

    if !ENV['CI'] || %w(postgres postgresql).include?(ENV['DB'])
      group :postgres, :postgresql do
        gem 'pg', '~> 1.1'
      end
    end
  end
end
