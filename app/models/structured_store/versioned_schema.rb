# frozen_string_literal: true

require 'json'

module StructuredStore
  # This model stores individual versions of each structured store schema
  class VersionedSchema < ApplicationRecord
    validates :json_schema, json_schema: { allow_blank: true, schema: :draft201909 }
    validates :name, presence: true, uniqueness: { scope: :version, case_sensitive: true }
    validates :version, presence: true, format: { with: Gem::Version::ANCHORED_VERSION_PATTERN }
    validate :json_schema_is_object
    validate :properties_are_resolvable

    store_accessor :json_schema, :definitions, :properties

    def self.table_name_prefix
      'structured_store_'
    end

    def self.latest(name)
      schemas = where(name: name)

      # Return nil if no schemas with this name exist
      return nil if schemas.empty?

      # Sort by version using gem_version and return the last one (highest version)
      schemas.max_by(&:gem_version)
    end

    def json_schema=(json)
      case json
      when String
        super(JSON.parse(json))
      else
        super
      end
    end

    private

    def json_schema_is_object
      errors.add(:json_schema, 'must be a JSON object') unless json_schema.nil? || json_schema.is_a?(Hash)
    end

    # Rejects schemas that Storable could not define attributes for, so they fail at install time
    # rather than when records using them are loaded.
    def properties_are_resolvable
      return unless json_schema.is_a?(Hash)

      inspector = StructuredStore::SchemaInspector.new(json_schema)
      properties = inspector.schema_hash['properties']
      return unless properties.is_a?(Hash)

      properties.each_key do |property_name|
        StructuredStore::RefResolvers::Registry.matching_resolver(inspector, property_name).define_attribute
      rescue StandardError => e
        errors.add(:json_schema, "property #{property_name.inspect} is not supported: #{e.message}")
      end
    end

    public

    def gem_version
      Gem::Version.new(version)
    end
  end
end
