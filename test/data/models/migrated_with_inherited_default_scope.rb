class RecordWithDefaultScope < ActiveRecord::Base
  self.abstract_class = true
  default_scope { where(deleted_at: nil) }
end

class MigratedWithInheritedDefaultScope < RecordWithDefaultScope
  translates :name
end
