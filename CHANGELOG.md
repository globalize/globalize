# Globalize Changelog

## Unreleased

* **Breaking with fallbacks:** `order`, `reorder`, `pluck`, `group` and `select` on a translated column no longer join the translations table under its own name, so SQL that refers to it, such as `where("post_translations.title LIKE 'H%'")`, raises an error. Join it with `with_translations(Globalize.fallbacks)`, which matches any of those translations. These queries are also no longer `DISTINCT`, so joining another association can return a record more than once, as it does without translations; and as they compare every fallback locale's translation, a database can't use an index on the column to order or group them by [Philip Arndt](https://github.com/parndt)
* Return each record once from `order`, `reorder` and `pluck` on a translated column when a record has translations in more than one fallback locale, and order by the translation each record shows, including when the query also filters on a translated column [#797](https://github.com/globalize/globalize/issues/797) by [Philip Arndt](https://github.com/parndt)
* Count each record once from `group` and `select` on a translated column when a record has translations in more than one fallback locale, and group by the translation each record shows; `having` on that column then filters on the same value by [Philip Arndt](https://github.com/parndt)
* Calculate translated columns, such as with `count(:title)` or `sum`, from the translation each record shows, so each record counts once unless the query also filters on a translated column by [Philip Arndt](https://github.com/parndt)
* Count relations ordered by a translated column, and don't change the relation that `order` is called on by [Philip Arndt](https://github.com/parndt)
* Only package `lib`, `CHANGELOG.md`, `LICENSE` and `README.md` in the gem, and add bug tracker, changelog and source code links to its metadata [#863](https://github.com/globalize/globalize/pull/863) by [Jonas S](https://github.com/rocket-turtle)
* Fix queries for `false` on a translated attribute, such as `Post.where(published: false)`, which searched for `NULL` instead [#866](https://github.com/globalize/globalize/pull/866) by [Vikash Agarwal](https://github.com/vikashagarwal)
* Move the data of every record when `create_translation_table!` or `drop_translation_table!` is called with `migrate_data: true`, including those a `default_scope` leaves out [#867](https://github.com/globalize/globalize/pull/867) by [Vikash Agarwal](https://github.com/vikashagarwal)
* Fix `ArgumentError` when the `:conditions` of a uniqueness validation on a translated attribute take the record as an argument [#868](https://github.com/globalize/globalize/pull/868) by [Vikash Agarwal](https://github.com/vikashagarwal)

## 8.0.0 (2026-12-21)

* Remove support for Rails versions lower than 8.0 and Ruby versions lower than 3.4 [#849](https://github.com/globalize/globalize/pull/849) by [Jonas S](https://github.com/rocket-turtle) and [Philip Arndt](https://github.com/parndt)
* Remove `Globalize.rails_7?`, `Globalize.rails_7_1?`, `Globalize.rails_7_2?` and the `Globalize::ACTIVE_RECORD_7`, `ACTIVE_RECORD_71` and `ACTIVE_RECORD_72` constants, which only compared Rails versions that are no longer supported [#849](https://github.com/globalize/globalize/pull/849) by [Jonas S](https://github.com/rocket-turtle) and [Philip Arndt](https://github.com/parndt)

## 7.2.0 (2026-12-21)

* Don't allocate option hashes on every attribute read of a translated model [#861](https://github.com/globalize/globalize/pull/861) by [Filipe Goncalves](https://github.com/basex)
* Fix `NameError: undefined local variable or method 'globalize_serialized_attributes'` when a gem loaded before Globalize (such as `audited`) serializes an attribute from its own `ActiveSupport.on_load(:active_record)` hook [#843](https://github.com/globalize/globalize/pull/843) by [Jatin Rajput](https://github.com/jatin-rajput829)
* Don't load `ActiveRecord::Base` on `require "globalize"` (regression from #843). Rails applied `config.filter_parameters` and other settings before the app's initializers ran, so e.g. `filter_attributes` stayed empty [#851](https://github.com/globalize/globalize/issues/851) by [Jonas S](https://github.com/rocket-turtle)
* Fix `drop_translation_table!` with `migrate_data: true` failing for models with more than one translated attribute [#834](https://github.com/globalize/globalize/pull/834), [#854](https://github.com/globalize/globalize/pull/854) by [Jan Klimke](https://github.com/jklimke)
* Fix `InverseOfAssociationNotFoundError` on Rails 7.0 and 7.1 when a translated model is named `Translation` [#818](https://github.com/globalize/globalize/pull/818) by [vollnhals](https://github.com/vollnhals)
* Fix broken pluralization with Rails 8.1 (wrong, singular table names) [#848](https://github.com/globalize/globalize/pull/848) by [Jonas S](https://github.com/rocket-turtle)
* Avoid constant cache invalidations in translated relations [#842](https://github.com/globalize/globalize/pull/842) by [Eisuke Matsushita](https://github.com/wt-l00)
* Release the database connection checked out while defining translated models on Rails 7.2+, which otherwise stayed leased to the defining thread [#853](https://github.com/globalize/globalize/pull/853) by [alexandre184](https://github.com/alexandre184)
* Warn when `encrypts` is used on a translated attribute, which doesn't encrypt its translations [#856](https://github.com/globalize/globalize/pull/856) by [Philip Arndt](https://github.com/parndt)
* Keep JSON and other typed values intact when `create_translation_table!` or `drop_translation_table!` moves data with `migrate_data: true` [#795](https://github.com/globalize/globalize/issues/795) by [Philip Arndt](https://github.com/parndt)
* Use the types declared with `attribute` for translated attributes, whether declared before or after `translates` [#611](https://github.com/globalize/globalize/issues/611), [#841](https://github.com/globalize/globalize/pull/841) by [Ryan Brown](https://github.com/rb1193)
* Write the foreign key of translations for models with a composite primary key, and validate their uniqueness against other records [#859](https://github.com/globalize/globalize/pull/859) by [Philip Arndt](https://github.com/parndt)
* Support models with `query_constraints` through a composite `foreign_key`, and explain the error when one is missing. On Rails 7.1, a translated model whose `query_constraints` need a composite foreign key now raises when it's defined, because Rails 7.1 can't build those translations [#812](https://github.com/globalize/globalize/issues/812) by [Philip Arndt](https://github.com/parndt)

## 7.1.3 (2026-05-25)

* Prevent creation of empty current translation [#832](https://github.com/globalize/globalize/pull/832) by [Arkadiy Zabazhanov](https://github.com/pyromaniac)

## 7.1.2 (2026-05-18)

* Coerce locale to symbol in `Attributes#contains?` [#844](https://github.com/globalize/globalize/pull/844) by [Arkadiy Zabazhanov](https://github.com/pyromaniac)

## 7.1.1 (2025-12-24)

* Fix automatic creation of empty stash entries for unassigned locales [#833](https://github.com/globalize/globalize/pull/833) by [Jules](https://github.com/jules-w2)

## 7.1.0 (2025-12-23)

* Add support for Rails 8.1.x [#838](https://github.com/globalize/globalize/pull/838) by [Jules](https://github.com/jules-w2)
* Add Ruby 3.4 to the test matrix [#830](https://github.com/globalize/globalize/pull/830) by [Jonas S](https://github.com/rocket-turtle)

## 7.0.0 (2024-12-20)

* Enable Rubygems Trusted Publishing
* Fix ActiveRecord load order issues using `ActiveSupport.on_load(:active_record)` [#816](https://github.com/globalize/globalize/pull/816) by [Rune Philosof](https://github.com/runephilosof-abtion)
* Allow custom `:dependent` option for translations association [#821](https://github.com/globalize/globalize/pull/821) by [Bruno Carvalho](https://github.com/brunodccarvalho)
* Don't specify `ignored_columns` unless necessary [#806](https://github.com/globalize/globalize/pull/806) by [Pat Leamon](https://github.com/stiak)
* Add Rails 8.0 and Ruby 3.3 to the test matrix [#826](https://github.com/globalize/globalize/pull/826) by [Jonas S](https://github.com/rocket-turtle)
* Support Rails 7.2; remove deprecation warning in rails 7.1 [#825](https://github.com/globalize/globalize/pull/825) by [Jonas S](https://github.com/rocket-turtle)
* Remove support for outdated Rails (lower than 7.0) and Ruby (lower than 3.0) [#824](https://github.com/globalize/globalize/pull/824) by [Jonas S](https://github.com/rocket-turtle)

## 6.3.0 (2023-10-22)

* Support ruby 3.2 rails 7.1 [#810](https://github.com/globalize/globalize/pull/810) by [Shinichi Maeshima](https://github.com/willnet)

## 6.2.1 (2022-05-24)

*  Changed serialize method in Rails 6.1.0+ [#798](https://github.com/globalize/globalize/pull/798) by [Alex](https://github.com/oivoodoo)

## 6.2.0 (2022-05-24)

* Fix asset precompile in docker build workflow [#799](https://github.com/globalize/globalize/pull/799) by [Diefferson Koderer Môro](https://github.com/djpremier)

## 6.1.0 (2022-02-25)

* Patch ActiveSupport in Rails 7.0.0+ [#792](https://github.com/globalize/globalize/pull/792) by [Daniel Chan](https://github.com/mynameisdaniel) and [Artis Raugulis](https://github.com/artisr)

## 6.0.1 (2021-06-23)

* Fix errors with Rails 6.1 and Ruby 3.0 [#778](https://github.com/globalize/globalize/pull/778) by [Andrew White](https://github.com/pixeltrix)
* Track `saved_changes` for Rails 5.1 and above [#780](https://github.com/globalize/globalize/pull/780) by [Peter Postma](https://github.com/ppostma)

## 6.0.0 (2021-01-11)

* Add `create_source_columns` option for migrations. [#715](https://github.com/globalize/globalize/pull/715) by [IlyasValiullov](https://github.com/IlyasValiullov)
* Autosave is now configurable, but defaults to false. [#736](https://github.com/globalize/globalize/pull/736) by [James Hart](https://github.com/hjhart)
* Fix foreign keys translation. [#769](https://github.com/globalize/globalize/pull/769) by [Sergey Tokarenko](https://github.com/stokarenko)

## 5.3.1 (2021-01-11)

* Fix foreign keys translation. [#773](https://github.com/globalize/globalize/pull/773) by [Sergey Tokarenko](https://github.com/stokarenko)

## 5.3.0 (2019-05-14)

* Prevent 'SystemStackError: stack level too deep' error on attribute reset. [#722](https://github.com/globalize/globalize/pull/722) by [Reinier de Lange](https://github.com/moiristo)
* Pass the `:limit` option for the FK column. [#721](https://github.com/globalize/globalize/pull/721) by [Denis Demchenko](https://github.com/lancedikson)
* Add support for Rails 6.0. [#718](https://github.com/globalize/globalize/pull/718) by [Chrıs Seelus](https://github.com/cseelus)
* FIX: stop registering the attr for Rails 4.2. [#711](https://github.com/globalize/globalize/pull/711) by [Adam Fernung](https://github.com/akfernun)

## 5.2.0 (2018-11-02)

* Add support for translated attributes to other QueryMethods and Calculations [#707](https://github.com/globalize/globalize/pull/707) by [kreintjes](https://github.com/kreintjes)
* Fix `read_attribute` for Rails changes. [#709](https://github.com/globalize/globalize/pull/709) by [ota42y](https://github.com/ota42y) and [nabuchi](https://github.com/nabuchi)
* Support array as an argument of order. [#675](https://github.com/globalize/globalize/pull/675) by [Maicol Bentancor](https://github.com/MaicolBen)
* `_reset_attribute` bugfix. [#674](https://github.com/globalize/globalize/pull/674) by [ota42y](https://github.com/ota42y)
* Add support for Rails 5.2 [#678](https://github.com/globalize/globalize/pull/678) by [kevin-jj](https://github.com/kevin-jj)
* Fix: wrong number of arguments for ActiveRecord 'attribute' method [#671](https://github.com/globalize/globalize/pull/671) by [Evgeny Danilov](https://github.com/jmelkor)
* Resolve deprecation warning: attribute is not an attribute known to Active Record. [#629](https://github.com/globalize/globalize/pull/629) by [Michael Rüffer](https://github.com/itschn)

## 5.1.0 (2018-01-15)

* Replaced `after_` callbacks with `before_` callbacks and set `autosave: true` by default. [#341](https://github.com/globalize/globalize/pull/341) by [Andrew Volozhanin](https://github.com/scarfacedeb)
* Add [RequestStore](https://github.com/steveklabnik/request_store) to make Globalize thread-safe again [#420](https://github.com/globalize/globalize/pull/420)
* Join the translations table when ordering by translated attributes (https://github.com/globalize/globalize/pull/447). (thanks [Thomas Maas](https://github.com/thomasmaas) & [Michal Cichra](https://github.com/mikz)).
* Add `unique` to `with_translation` to prevent duplicates if fallbacks are defined and the queried locale is not the fallback language. [#489](https://github.com/globalize/globalize/pull/489) by [krisdigital](https://github.com/krisdigital)

## 5.0.1 (2015-02-15)

* Don't touch table when model is loaded. [#412](https://github.com/globalize/globalize/pull/412)
* Remove handling for locale attribute on parent model [#411](https://github.com/globalize/globalize/pull/411) by awesome [Tekin Suleyman](https://github.com/tekin).

## 5.0.0 (2015-02-03)
* Added support for Rails 4.2, but removed support for every previous version of Rails.  This is a backward incompatible change, thus the version is now 5.0.0. (thanks [Nico Ritsche](https://github.com/ncri) and others). [#396](https://github.com/globalize/globalize/pull/396).

## 4.0.3 (2014-11-24)
* Fixes a problem where after dup the dup'd model and the original model shared a translation instance, which means that if you mutate a translated field on the dup and save it, the original becomes a clone of the dup. [#352](https://github.com/globalize/globalize/pull/352).
* Deprecated `with_required_attributes`, `required_attributes`, and `required_translated_attributes`. `with_translations` no longer invokes `with_required_attributes`. [#355](https://github.com/globalize/globalize/pull/355).
* Removed all usages of `Thread.local`. [#374](https://github.com/globalize/globalize/pull/374). (thanks [Hubert Lee](https://github.com/hube)).
* Added `available_locales` method. This duplicates `translated_locales` method, but it doesn't use a separate `DISTINCT` query. [#339](https://github.com/globalize/globalize/pull/339). (thanks [Andrew Volozhanin](https://github.com/scarfacedeb)).

## 4.0.2 (2014-06-29)
* Use `reflections` class method so `ensure_foreign_key_for` works in AR >= 4.1.2, fixes [#353](https://github.com/globalize/globalize/pull/353).
* Set `touch:true` on `belongs_to` for the globalized model, fixes [#330](https://github.com/globalize/globalize/pull/330) (thanks [shlensky](https://github.com/shlensky)).
* Accept optional arguments passed to `where_values_hash`, fixes [#354](https://github.com/globalize/globalize/pull/354) (thanks [felixbuenemann](https://github.com/felixbuenemann)).

## 4.0.1 (2014-03-29)
* Fix bug where `with_translations` only works if called after `where` in relation chain, fixes [#343](https://github.com/globalize/globalize/issues/343).
* Use `preload` and `joins` instead of `includes` in `with_translations`, fixes [#329](https://github.com/globalize/globalize/issues/329) (thanks [Andrew Volozhanin](https://github.com/scarfacedeb)).
* Update `database_cleaner` dependency to 1.2.0.
* Support use of `first`/`take`/`last` with limit on queries with translated attributes, fixes [#322](https://github.com/globalize/globalize/issues/322) (thanks [prusswan](https://github.com/prusswan)).
* Ensure that options are always extracted from `attr_names` in `Globalize::ActiveRecord::ActMacro#translates`, PR [#319](https://github.com/globalize/globalize/pull/319) (thanks [Marek](https://github.com/keram)).

## 4.0.0 (2014-01-04)
* Extract all versioning-related code to separate [globalize-versioning](https://github.com/globalize/globalize-versioning) gem.

## 4.0.0.alpha.5 (2014-01-04)
* Fix issue where globalize breaks has_many through when model called with `where` (thanks [Paul McMahon](https://github.com/pwim)).
* Modify dup so that translations are copied, and remove custom clone code to conform to Rails/AR semantics (thanks [Paul McMahon](https://github.com/pwim)).

## 4.0.0.alpha.4 (2013-12-30)
* Add this changelog.
* Add contributing guidelines.
* Group options into more structured methods in act_macro.rb.
* Remove dynamic finder code from globalize3, no longer used in AR4.
* Get hash of translated attributes by calling attribute on model, not translation.
* Define translation readers/writers in separate methods.
* Test against AR 4.1 and AR 4.0.
* Switch to minitest-reporters for colouring output from minitest.
* Remove find_or_instantiator_by_attributes which is no longer used in AR4.
* Set I18n.available_locales in tests to avoid deprecation message.
* Reorganize specs into describe blocks to clarify object of specs.

## 4.0.0.alpha.3 (2013-12-18)

* Move ActiveRecord::Relation#where_values_hash patch into globalize relation class to avoid monkeypatching.
* Add Code Climate Score (thanks [BrandonMathis](https://github.com/BrandonMathis)).
* Query using Globalize.fallbacks rather than locale only when fetching a record (thanks [@huoxito](https://github.com/huoxito)).
* Use a module (QueryMethods) rather than a class for overriding functionality of ActiveRecord::Relation.
* Use ActiveRecord::Relation#extending! to extend ActiveRecord::Base#relation with QueryMethods, works with associations as well.

## 4.0.0.alpha.2 (2013-10-24)

* Add license to gemspec.
* Update references to ActiveRecord 3 -> ActiveRecord.
* Replace references to globalize3 with globalize and remove references to ActiveRecord 3.x.
* Document `3-0-stable` branch in readme.
* Convert test syntax to MiniTest::Spec.
* Extract easy accessors functionality, moved to new [globalize-accessors](https://github.com/globalize/globalize-accessors) gem.
* Check that `first` is not nil before reloading translations, fixes [#282](https://github.com/globalize/globalize/issues/282).
* Duplicate arguments in query finders before modifying them, fixes [#284](https://github.com/globalize/globalize/issues/284).
* Add test for `find_or_create_by` with translated attribute.

## 4.0.0.alpha.1 (2013-10-09)

* Initial release of Rails 4-compatible gem.

## 3.1.0 (2014-01-25)

* Backport scope support on uniqueness validation from 4.0, drop support for ActiveRecord < 3.1, fixes [#324](https://github.com/globalize/globalize/issues/324).

## 3.0.5 (2015-04-24)

* Now working properly with the squeel library. (thanks [Toru Mori](https://github.com/torumori)). See [#437](https://github.com/globalize/globalize/pull/437)

## 3.0.4 (2014-01-08)

* Extract all versioning-related code to separate [globalize-versioning](https://github.com/globalize/globalize-versioning) gem.

## 3.0.3 (2013-12-26)

* Ensure that foreign key is always set when saving translations (thanks [Andrew Feng](https://github.com/mingliangfeng)).
* Patch I18n to add back I18n.interpolate after it was removed (accidentally?) in v0.5.2 (see [svenfuchs/i18n#232](https://github.com/svenfuchs/i18n/issues/232). Hopefully this patch will be temporary.
* Explicitly test compatibility with FriendlyId to avoid issues like [#306](https://github.com/globalize/globalize/issues/306).
* Only override ActiveRecord::Base#relation to patch where_values_hash if using AR >= 3.2.1.

## 3.0.2 (2013-12-07)

* Alias `ActiveRecord::Base#relation` and include query method overrides as module, fixes [#306](https://github.com/globalize/globalize/issues/306) and [norman/friendly_id#485](https://github.com/norman/friendly_id/issues/485).

## 3.0.1 (2013-11-07)

* Move `ActiveRecord::Relation#where_values_hash` patch to Globalize-specific Relation class that inherits from `ActiveRecord::Relation` to fix compatibility issue with Squeel ([#288](https://github.com/globalize/globalize/issues/288)).
* Use FriendlyId pattern for overriding `ActiveRecord::Base#relation` to avoid conflict.
* Remove `:null => false` condition on reference to parent model in translation table migration, partial fix for [refinery/refinerycms#2450](https://github.com/refinery/refinerycms/issues/2450).

## 3.0.0 (2013-10-24)

* Initial release with new version numbering.
