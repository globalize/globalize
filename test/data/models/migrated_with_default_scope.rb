class MigratedWithDefaultScope < ActiveRecord::Base
  default_scope { where(deleted_at: nil) }
  translates :name
end
