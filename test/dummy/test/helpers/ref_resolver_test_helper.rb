# frozen_string_literal: true

# Shared assertions for RefResolver tests that build a StoreRecord from a JSON
# schema and exercise the generated "foo" accessor.
module RefResolverTestHelper
  def build_store_record(schema)
    StoreRecord.new(store_versioned_schema: StructuredStore::VersionedSchema.new(json_schema: schema))
  end

  def assert_foo_string_accessor(schema)
    store_record = build_store_record(schema)

    assert_nil store_record.foo
    store_record.foo = 'bar'
    assert_equal 'bar', store_record.foo
  end

  # An unsupported type is rejected when the schema is saved, but a record already using it still loads
  def assert_unsupported_foo_type_rejected(schema)
    assert_unsupported_property_rejected(schema, 'foo', 'Unsupported attribute type: "object" for property \'foo\'')
  end

  def assert_unsupported_property_rejected(schema, property_name, message)
    versioned_schema = StructuredStore::VersionedSchema.new(name: 'Unsupported', version: '1.0.0', json_schema: schema)

    assert_not versioned_schema.valid?
    assert_includes versioned_schema.errors[:json_schema],
                    "property #{property_name.inspect} is not supported: #{message}"

    store_record = StoreRecord.new(store_versioned_schema: versioned_schema)
    store_record.public_send("#{property_name}=", nil)
    assert_nil store_record.public_send(property_name)
  end
end
