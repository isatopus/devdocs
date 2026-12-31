module Docs
  class Elasticsearch
    class EntriesFilter < Docs::EntriesFilter
      STATIC_TYPES = {
        'elasticsearch/configuration-reference' => 'Configuration',
        'elasticsearch/index-settings' => 'Index Settings',
        'elasticsearch/index-lifecycle-actions' => 'Index Lifecycle',
        'elasticsearch/command-line-tools' => 'CLI Tools',
        'elasticsearch/rest-apis' => 'REST APIs',
        'ingest-processor' => 'Ingest Processors'
      }.freeze

      SUBGROUP_PREFIXES = {
        'elasticsearch/mapping-reference' => ['Mapping', 'Mapping'],
        'query-languages/query-dsl' => ['Query DSL', 'Query DSL'],
        'aggregations' => ['Aggregations', 'Aggregations'],
        'text-analysis' => ['Text Analysis', 'Text analysis components']
      }.freeze

      def get_name
        h1 = at_css('h1')&.content&.strip
        return h1 if h1.present?

        crumbs = result[:es_breadcrumbs]
        return crumbs.last if crumbs.present?

        slug.split('/').last.tr('-_', ' ').capitalize
      end

      def get_type
        STATIC_TYPES.each do |prefix, type|
          return type if slug == prefix || slug.start_with?("#{prefix}/")
        end

        SUBGROUP_PREFIXES.each do |prefix, (label, crumb_match)|
          next unless slug == prefix || slug.start_with?("#{prefix}/")

          subgroup = breadcrumb_subgroup(crumb_match)
          return subgroup ? "#{label}: #{subgroup}" : label
        end

        'Elasticsearch'
      end

      private

      # Extract the immediate subgroup name right after the top-level section label
      # in Elastic's BreadcrumbList JSON-LD (excluding the page title itself).
      # Example:
      #   ['Docs', 'Reference', 'Elasticsearch', 'Query languages', 'Query DSL', 'Compound queries', 'Boolean query']
      #   -> 'Compound queries'
      def breadcrumb_subgroup(crumb_match)
        crumbs = result[:es_breadcrumbs]
        return nil unless crumbs.is_a?(Array) && crumbs.length >= 2

        parents = crumbs[0...-1]
        idx = parents.index { |c| c.casecmp?(crumb_match) }
        return nil unless idx && idx + 1 < parents.length

        parents[idx + 1].sub(/ reference\z/i, '')
      end
    end
  end
end
