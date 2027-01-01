require "digest"

module Globalize
  module ActiveRecord
    class TranslatedAttributesWhereChain < ::ActiveRecord::QueryMethods::WhereChain
      def not(opts, *rest)
        if parsed = @scope.clone.parse_translated_conditions(opts)
          @scope.join_translations.where.not(parsed, *rest)
        else
          super
        end
      end
    end

    # A translated column's value selected under the column's name. Counting
    # the relation counts the value itself, as an alias isn't valid there.
    class TranslatedSelection < Arel::Nodes::As; end

    # A translated column's value selected only so the relation can be
    # ordered by it, which counting the relation leaves out.
    class TranslatedOrderSelection < TranslatedSelection; end

    # Every column of the record, selected only because ordering by a
    # translated column selects that too. Counting the relation leaves it out.
    class TranslatedOrderStar < Arel::Attributes::Attribute; end

    # A function over a translated column, which pluck casts with the
    # column's type as it would the column itself.
    class TranslatedValue < Arel::Nodes::NamedFunction
      attr_reader :type_caster

      def initialize(name, expressions, type_caster)
        super(name, expressions)
        @type_caster = type_caster
      end

      # A function aliases itself in place, which would also alias it where
      # it's reused, such as in the GROUP BY that a grouped calculation selects.
      def as(aliaz)
        Arel::Nodes::As.new(self, Arel::Nodes::SqlLiteral.new(aliaz))
      end
    end

    # The value of a translated column that a record shows, with the name and
    # type that Rails needs to build a condition on it as it would on a column.
    class TranslatedCondition < Arel::Nodes::Grouping
      attr_reader :name, :type_caster

      def initialize(value, name, type_caster)
        super(value)
        @name = name
        @type_caster = type_caster
      end

      def able_to_type_cast?
        true
      end
    end

    module TranslatedAttributesQuery
      def where(opts = :chain, *rest)
        if opts == :chain
          TranslatedAttributesWhereChain.new(spawn)
        elsif parsed = parse_translated_conditions(opts)
          join_translations.where(parsed, *rest)
        else
          super
        end
      end

      def having(opts, *rest)
        # Groups made from the translations each record shows are filtered on
        # the same values, whichever of `group` and `having` comes first. Every
        # record in a group shows the same one, so this filters the records:
        # MySQL doesn't accept the value in HAVING.
        if respond_to?(:translated_attribute_names) && opts.is_a?(Hash) && filters_groups_on_shown_translations? &&
            (keys = opts.symbolize_keys.keys & translated_attribute_names).present?
          relation = spawn
          conditions = opts.symbolize_keys
          keys.each do |key|
            relation.where!(relation.send(:fallback_translation_predicate, key, conditions.delete(key)))
          end
          conditions.empty? ? relation : relation.having!(conditions)
        elsif parsed = parse_translated_conditions(opts)
          join_translations.having(parsed, *rest)
        else
          super
        end
      end

      def order(opts, *rest)
        if respond_to?(:translated_attribute_names) && translated_order?(opts)
          relation = spawn_with_translated_columns
          relation.order!(*relation.send(:parse_translated_order, opts))
        else
          super
        end
      end

      def reorder(opts, *rest)
        if respond_to?(:translated_attribute_names) && translated_order?(opts)
          relation = spawn_with_translated_columns
          relation.reorder!(*relation.send(:parse_translated_order, opts))
        else
          super
        end
      end

      def group(*columns)
        if respond_to?(:translated_attribute_names) && translated_columns?(columns)
          relation = spawn_with_translated_columns
          relation.group(*relation.send(:parse_translated_columns, columns))
        else
          super
        end
      end

      def select(*columns)
        if respond_to?(:translated_attribute_names) && translated_columns?(columns)
          relation = spawn_with_translated_columns
          relation.select(*relation.send(:parse_translated_columns, columns) { |column, value|
            value.is_a?(String) ? value : TranslatedSelection.new(value, Arel.sql(connection.quote_column_name(column)))
          })
        else
          super
        end
      end

      def exists?(conditions = :none)
        if parsed = parse_translated_conditions(conditions)
          with_translations_in_fallbacks.exists?(parsed)
        else
          super
        end
      end

      def calculate(*args)
        column_name = args[1]
        if args[0].to_s == "count" && column_name.nil? && select_values.any?(TranslatedSelection)
          relation = spawn
          selected = select_values.grep_v(TranslatedOrderSelection).grep_v(TranslatedOrderStar)
          # COUNT only takes one expression, and each row is a record to count.
          selected = [] if selected.many? && !distinct_value
          relation.select_values = selected.map { |value| TranslatedSelection === value ? value.left : value }
          relation.calculate(*args)
        elsif respond_to?(:translated_attribute_names) && translated_column?(column_name)
          relation = spawn_with_translated_columns
          args[1] = relation.send(:parse_translated_columns, [column_name]).first
          relation.calculate(*args)
        else
          super
        end
      end

      def pluck(*column_names)
        if respond_to?(:translated_attribute_names) && translated_columns?(column_names)
          relation = spawn_with_translated_columns
          relation.pluck(*relation.send(:parse_translated_columns, column_names))
        else
          super
        end
      end

      def with_translations_in_fallbacks
        with_translations(Globalize.fallbacks)
      end

      def parse_translated_conditions(opts)
        if opts.is_a?(Hash) && respond_to?(:translated_attribute_names) && (keys = opts.symbolize_keys.keys & translated_attribute_names).present?
          opts = opts.dup
          keys.each { |key| opts[translated_column_name(key)] = opts.delete(opts.key?(key) ? key : key.to_s) }
          opts
        end
      end

      def join_translations(relation = self)
        if relation.joins_values.include?(:translations)
          relation
        else
          relation.with_translations_in_fallbacks
        end
      end

      private

      # A copy of the relation that translated columns can be read from. With one
      # locale to read, joining the translations gives a record a single row.
      # With more, each locale's translation is joined separately when a column
      # is read.
      def spawn_with_translated_columns
        Globalize.fallbacks.many? ? spawn : join_translations.spawn
      end

      # Whether translated columns are read from the translations the query has
      # joined. Joining every fallback locale, as filtering on a translated
      # column does, gives a record a row for each of its translations. Reading
      # the value the record shows instead makes those rows the same, and the
      # query is distinct, so the record is returned once.
      def reads_joined_translations?
        joins_values.include?(:translations) && !(Globalize.fallbacks.many? && translations_joined_in_fallbacks?)
      end

      def translations_joined_in_fallbacks?
        locales = Globalize.fallbacks.to_set(&:to_s)
        where_clause.send(:predicates).any? do |predicate|
          predicate.is_a?(Arel::Nodes::HomogeneousIn) && predicate.equality? &&
            predicate.attribute == translation_class.arel_table[:locale] && predicate.values.to_set(&:to_s) == locales
        end
      end

      def arel_translated_order_node(column, direction)
        unless translated_column?(column)
          return self.arel_table[column].send(direction)
        end

        value = reads_joined_translations? ? translation_class.arel_table[column] : fallback_translation_value(column)
        selected = TranslatedOrderSelection.new(value, Arel.sql(connection.quote_column_name(column)))

        # Select the value too: Postgres only orders a distinct query by the
        # expressions it selects, and filtering on translations makes it distinct.
        if select_values.empty?
          self.select_values = [TranslatedOrderStar.new(arel_table, Arel.star), selected]
        elsif !select_values.include?(selected)
          self.select_values += [selected]
        end

        value.send(direction)
      end

      # The value of a translated column that a record shows: the first one in
      # the current locale's fallbacks that is present. Each fallback locale's
      # translation is joined separately, so every record stays one row.
      def fallback_translation_value(column)
        type = translation_class.type_for_attribute(column)
        # Only text can be empty: comparing other types with '' is an error on
        # some databases.
        blank_as_null = fallbacks_for_empty_translations? &&
          %i[string text].include?(translation_class.columns_hash[column.to_s]&.type)

        values = Globalize.fallbacks.map do |locale|
          value = fallback_translation_table(locale)[column]
          blank_as_null ? TranslatedValue.new("NULLIF", [value, Arel::Nodes.build_quoted("")], type) : value
        end

        require_fallback_translation
        values.one? ? values.first : TranslatedValue.new("COALESCE", values, type)
      end

      # Leave out records with no translation in any fallback locale, as an
      # inner join to them would, so where they sort doesn't depend on how the
      # database orders NULLs. Preload the translations, as joining them does.
      def require_fallback_translation
        preload!(:translations)
        joined = Globalize.fallbacks.map { |locale| fallback_translation_table(locale)[:locale].not_eq(nil) }
        condition = Arel::Nodes::Grouping.new(joined.inject { |any, other| any.or(other) })
        where!(condition) unless where_clause.send(:predicates).include?(condition)
      end

      def fallback_translation_predicate(column, value)
        attribute = TranslatedCondition.new(fallback_translation_value(column), column.to_s, translation_class.type_for_attribute(column))
        # Rails reads the attributes of new records from the equalities in WHERE,
        # which only works for columns. Grouping the condition hides it from that.
        Arel::Nodes::Grouping.new(translation_class.predicate_builder.build(attribute, value))
      end

      def filters_groups_on_shown_translations?
        fallback_translations_joined? || (Globalize.fallbacks.many? && !reads_joined_translations?)
      end

      def fallback_translations_joined?
        Globalize.fallbacks.any? { |locale| fallback_translation_joined?(fallback_translation_alias(locale)) }
      end

      def fallback_translation_joined?(table)
        joins_values.any? { |join| join.is_a?(Arel::Nodes::OuterJoin) && join.left == table }
      end

      # Name the alias after a digest of the table and locale: the locale can
      # come from a request, so it mustn't appear in the name, and a long table
      # name with a suffix wouldn't fit within database identifier limits.
      def fallback_translation_alias(locale)
        digest = Digest::SHA256.hexdigest("#{translations_table_name} #{locale}")[0, 16]
        translation_class.arel_table.alias("translations_#{digest}")
      end

      def fallback_translation_table(locale)
        table = fallback_translation_alias(locale)
        return table if fallback_translation_joined?(table)

        reflection = reflect_on_association(:translations)
        conditions = Array(reflection.foreign_key).zip(Array(reflection.active_record_primary_key)).map do |foreign_key, primary_key|
          table[foreign_key].eq(arel_table[primary_key])
        end
        conditions << table[:locale].eq(locale.to_s)

        self.joins_values += [Arel::Nodes::OuterJoin.new(table, Arel::Nodes::On.new(Arel::Nodes::And.new(conditions)))]
        table
      end

      def translated_order?(opts)
        case opts
        when Hash then translated_columns?(opts.keys)
        when Array, Symbol then translated_columns?([opts])
        end
      end

      def parse_translated_order(opts)
        directions = opts.is_a?(Hash) ? opts : Array(opts).to_h { |column| [column, :asc] }
        directions.map { |column, direction| arel_translated_order_node(column, direction) }
      end

      # Replace translated columns with what to read them from, which a block
      # can wrap.
      def parse_translated_columns(columns)
        columns.flatten.map do |column|
          next column unless translated_column?(column)

          value = reads_joined_translations? ? translated_column_name(column) : fallback_translation_value(column)
          block_given? ? yield(column, value) : value
        end
      end

      def translated_columns?(columns)
        (columns.flatten & translated_attribute_names).present?
      end

      def translated_column?(column)
        translated_attribute_names.include?(column)
      end
    end
  end
end
