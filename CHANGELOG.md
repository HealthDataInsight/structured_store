<!-- markdownlint-disable-file MD024 -->
# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Changed

- **Breaking:** require Rails `>= 8.0` and Ruby `>= 3.2.0` (previously Rails `>= 7.0`
  and Ruby `>= 3.1.0`). Rails 7.2 and earlier are end-of-life.
- Test against Rails 8.0 and 8.1 via an Appraisal CI matrix.
- `mise run test` runs the suite, starting a throwaway PostgreSQL when `DATABASE_URL` is unset.

### Fixed

- Store columns are now validated against their JSON schema, as documented. Properties set to `nil` are
  treated as absent.
- `VersionedSchema` rejects schemas that are not JSON objects or that use a property type or `$ref` no
  registered resolver supports, and `create_versioned_schema` now raises when a schema fails validation.
- Records whose schema has an unsupported property, or is not a JSON object, still load instead of raising;
  the property keeps a plain store accessor and the problem is logged.
- `$ref`s to draft 2019-09 `#/$defs/...` definitions are supported alongside `#/definitions/...`.
- Property resolvers are rebuilt when a record's schema changes.
- Records loaded from the database define their store accessors on first use, so eager loading the schema
  association avoids a schema query per record, and `SchemaInspector` now memoizes the parsed schema.

### Security

- Update the `rubyzip` development dependency to 3.9.0, which properly verifies AES-encrypted zip entries and enforces entry size limits when reading.
- Update `rack` to 3.2.9, `addressable` to 2.10.0, `websocket-driver` to 0.9.2,
  `crass` to 1.0.10 and `action_text-trix` to 2.1.21 in the development lockfile.

## [1.1.3] - 2026-02-25

### Fixed

- Allow json schemer to validate with external refs

## [1.1.2] - 2026-02-24

### Fixed

- JsonDateRangeResolver fixed for custom store column

## [1.1.1] - 2025-12-16

### Fixed

- Store attributes can be assigned with `new`, `create` and `create!`

## [1.1.0] - 2025-12-03

### Added

- All `belongs_to` options (e.g., `foreign_key:`, `optional:`, `inverse_of:`, `touch:`) can now be passed directly through `structured_store`

## [1.0.1] - 2025-11-12

### Fixed

- Fixed changelog and source code URIs in gemspec to remove incorrect `.git` extensions that broke links on the gem page

## [1.0.0] - 2025-11-12

### Added

- Added tested examples using Binary JSON and non-JSON store columns (vanilla binary and text)
- The Rails JSON Schema validator can now call a lambda schema
- Support for JSON schema properties with `type: "array"` with support for `$ref`, `string`, `integer` and `boolean` items

### Changed

- The structured_store column is now explicitly named to allow for alternative store names and multiple stores per record
- `BlankRefResolver` now handles array types in addition to scalar types
- Refactored resolver constructor interface for cleaner architecture
- Registry methods simplified with cleaner separation of concerns

## [0.1.0]

### Added

- Created a Rails JSON Schema validator to validate JSON attributes
- Added a VersionedSchema model and migration generator to manage schemas
- The Storable concern adds structured store functionality to models with a JSON store column
- RefResolvers registry allows you to resolve custom $ref URIs, enabling composite fields and external lookups
- Example custom lookup resolver included in the test app tests
- New JsonDateRangeResolver for composite date ranges
- Added a SchemaInspector to abstract away schema inspection and validation

[unreleased]: https://github.com/HealthDataInsight/structured_store/compare/v1.1.3...HEAD
[1.1.3]: https://github.com/HealthDataInsight/structured_store/compare/v1.1.2...v1.1.3
[1.1.2]: https://github.com/HealthDataInsight/structured_store/compare/v1.1.1...v1.1.2
[1.1.1]: https://github.com/HealthDataInsight/structured_store/compare/v1.1.0...v1.1.1
[1.1.0]: https://github.com/HealthDataInsight/structured_store/compare/v1.0.1...v1.1.0
[1.0.1]: https://github.com/HealthDataInsight/structured_store/compare/v1.0.0...v1.0.1
[1.0.0]: https://github.com/HealthDataInsight/structured_store/compare/v0.1.0...v1.0.0
[0.1.0]: https://github.com/HealthDataInsight/structured_store/releases/tag/v0.1.0
