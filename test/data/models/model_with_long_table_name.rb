class ModelWithLongTableName < ActiveRecord::Base
  # As long as Postgres allows.
  translates :name, table_name: "long_table_name_translations".ljust(63, "_x")
end
