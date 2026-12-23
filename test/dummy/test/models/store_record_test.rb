require_relative '../../../test_helper'
require_relative '../helpers/store_accessor_test_helper'

# This tests the StoreRecord model
class StoreRecordTest < ActiveSupport::TestCase
  include StoreAccessorTestHelper

  test 'works with different schema versions' do
    # Create version 1 schema
    schema_v1 = StructuredStore::VersionedSchema.create!(
      name: 'test_schema',
      version: '1.0.0',
      json_schema: {
        'type' => 'object',
        'properties' => {
          'name' => { 'type' => 'string' }
        }
      }
    )

    # Create version 2 schema with additional field
    schema_v2 = StructuredStore::VersionedSchema.create!(
      name: 'test_schema',
      version: '2.0.0',
      json_schema: {
        'type' => 'object',
        'properties' => {
          'name' => { 'type' => 'string' },
          'description' => { 'type' => 'string' }
        }
      }
    )

    # Test with v1 schema
    record_v1 = StoreRecord.new(store_versioned_schema: schema_v1)
    assert record_v1.respond_to?(:name)
    assert_not record_v1.respond_to?(:description)

    # Test with v2 schema
    record_v2 = StoreRecord.new(store_versioned_schema: schema_v2)
    assert record_v2.respond_to?(:name)
    assert record_v2.respond_to?(:description)
  end

  test 'record loads when its schema has a property no resolver supports' do
    record = StoreRecord.create!(store_versioned_schema: structured_store_versioned_schemas(:party),
                                 party_theme: 'Disco')
    # Simulate a schema row saved before install-time validation existed
    record.store_versioned_schema.update_column(:json_schema, {
                                                  'type' => 'object',
                                                  'properties' => {
                                                    'party_theme' => { 'type' => 'string' },
                                                    'score' => { 'type' => 'number' },
                                                    'kind' => { 'enum' => %w[a b] },
                                                    'other' => { '$ref' => 'external://unknown/' }
                                                  }
                                                })

    loaded = StoreRecord.find(record.id)

    assert_equal 'Disco', loaded.party_theme
    loaded.score = 1.5
    assert_in_delta 1.5, loaded.score
  end

  test 'record loads when its schema is not a JSON object' do
    record = StoreRecord.create!(store_versioned_schema: structured_store_versioned_schemas(:party))
    record.store_versioned_schema.update_column(:json_schema, [])

    loaded = StoreRecord.find(record.id)

    assert_not loaded.respond_to?(:party_theme)
    assert loaded.valid?
  end

  test 'supports $defs references' do
    schema = StructuredStore::VersionedSchema.create!(
      name: 'defs_schema', version: '1.0.0',
      json_schema: {
        '$schema' => 'https://json-schema.org/draft/2019-09/schema',
        'type' => 'object',
        '$defs' => { 'colour' => { 'type' => 'string', 'enum' => %w[red blue] } },
        'properties' => { 'colour' => { '$ref' => '#/$defs/colour' } }
      }
    )
    record = StoreRecord.new(store_versioned_schema: schema, colour: 'red')

    assert_equal 'red', record.colour
    assert_equal [%w[red red], %w[blue blue]], record.property_resolvers('store')['colour'].options_array
  end

  test 'validates store contents against the JSON schema' do
    schema = StructuredStore::VersionedSchema.create!(
      name: 'validated_schema', version: '1.0.0',
      json_schema: {
        'type' => 'object',
        'properties' => {
          'role' => { 'type' => 'string', 'enum' => %w[viewer editor] },
          'count' => { 'type' => 'integer' }
        },
        'required' => ['role'],
        'additionalProperties' => false
      }
    )

    record = StoreRecord.new(store_versioned_schema: schema)
    assert_not record.valid?

    record.role = 'admin'
    assert_not record.valid?

    record.role = 'viewer'
    record.count = 'many'
    assert_not record.valid?

    record.count = nil
    assert record.valid?

    record.store['extra'] = 1
    assert_not record.valid?
  end

  test 'redefining accessors after a schema change uses the new schema' do
    schema_v2 = StructuredStore::VersionedSchema.create!(
      name: 'swap_schema', version: '2.0.0',
      json_schema: {
        'type' => 'object',
        'definitions' => { 'size' => { 'type' => 'string', 'enum' => %w[small large] } },
        'properties' => { 'party_theme' => { 'type' => 'string' }, 'size' => { '$ref' => '#/definitions/size' } }
      }
    )
    record = StoreRecord.new(store_versioned_schema: structured_store_versioned_schemas(:party))
    assert_equal %w[party_theme balloon_count], record.property_resolvers('store').keys

    record.store_versioned_schema = schema_v2
    record.define_store_accessors_for_column('store')

    resolvers = record.property_resolvers('store')
    assert_equal %w[party_theme size], resolvers.keys
    assert_kind_of StructuredStore::RefResolvers::DefinitionsResolver, resolvers['size']
    record.size = 'small'
    assert_equal 'small', record.size
  end

  test 'loading records with eager loaded schemas does not query each schema' do
    3.times { |i| StoreRecord.create!(store_versioned_schema: structured_store_versioned_schemas(:party), balloon_count: i) }

    records = nil
    # Outside a request there is no query cache to hide repeated schema queries
    StoreRecord.uncached do
      assert_queries_count(2) { records = StoreRecord.includes(:store_versioned_schema).to_a }
      assert_no_queries { assert_equal [0, 1, 2], records.map(&:balloon_count).sort }
    end
  end

  private

  def klass
    ::StoreRecord
  end
end
