module Docs
  class Prometheus
    class EntriesFilter < Docs::EntriesFilter
      SECTION_TYPES = {
        'introduction' => 'Introduction',
        'concepts' => 'Concepts',
        'guides' => 'Guides',
        'tutorials' => 'Tutorials',
        'practices' => 'Practices',
        'operating' => 'Operating',
        'instrumenting' => 'Instrumenting',
        'alerting' => 'Alerting',
        'visualization' => 'Visualization',
        'specs' => 'Specifications'
      }.freeze

      PROMETHEUS_SUBTYPES = {
        'command-line' => 'Prometheus: Command-line',
        'configuration' => 'Prometheus: Configuration',
        'querying' => 'Prometheus: Querying'
      }.freeze

      ALERTING_NAME_OVERRIDES = {
        'alerting/latest/configuration/' => 'Alertmanager configuration',
        'alerting/latest/https/' => 'Alertmanager HTTPS and authentication',
        'alerting/latest/management_api/' => 'Alertmanager Management API'
      }.freeze

      def get_name
        ALERTING_NAME_OVERRIDES.fetch(slug) { at_css('h1').content.strip }
      end

      def get_type
        segments = slug.split('/')
        if segments.first == 'prometheus' && segments[1] == 'latest'
          PROMETHEUS_SUBTYPES.fetch(segments[2], 'Prometheus')
        else
          SECTION_TYPES.fetch(segments.first, segments.first.capitalize)
        end
      end

      def additional_entries
        return [] unless slug == 'prometheus/latest/querying/functions/'

        css('h2[id]').each_with_object([]) do |node, entries|
          code = node.at_css('code')
          next unless code
          entries << [code.content.strip, node['id'], 'Query functions']
        end
      end
    end
  end
end
