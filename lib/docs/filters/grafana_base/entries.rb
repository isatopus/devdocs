module Docs
  class GrafanaBase
    class EntriesFilter < Docs::EntriesFilter
      # Maps URL prefixes or breadcrumb labels to crisp DevDocs sidebar categories.
      PREFIX_TYPES = {
        'reference/components/' => ->(parts) { parts[2] ? "Components: #{parts[2]}" : 'Components' },
        'reference/config-blocks/' => ->(_) { 'Config blocks' },
        'reference/cli/' => ->(_) { 'CLI reference' },
        'reference/stdlib/' => ->(_) { 'Standard library' },
        'reference/http/' => ->(_) { 'HTTP API' },
        'developer-resources/api-reference/http-api/' => ->(_) { 'HTTP API' },
        'visualizations/panels-visualizations/' => ->(_) { 'Visualizations' },
        'visualizations/simplified-exploration/' => ->(_) { 'Explore & Drilldown' },
        'visualizations/dashboards/' => ->(_) { 'Dashboards' },
        'visualizations/explore/' => ->(_) { 'Explore & Drilldown' },
        'datasources/' => ->(_) { 'Data sources' },
        'alerting/' => ->(_) { 'Alerting' },
        'setup-grafana/' => ->(_) { 'Setup' },
        'administration/' => ->(_) { 'Administration' },
        'as-code/' => ->(_) { 'As code' },
        'traceql/' => ->(_) { 'TraceQL' },
        'set-up-for-tracing/' => ->(_) { 'Set up tracing' },
        'metrics-from-traces/' => ->(_) { 'Metrics from traces' },
        'reference-tempo-architecture/' => ->(_) { 'Architecture' }
      }.freeze

      def get_name
        article = at_css('#doc-article-text') || doc
        h1 = article.at_css('h1')
        raw = h1 ? h1.content.squish : nil

        if raw.blank?
          crumbs = breadcrumb_parts
          raw = crumbs.last
        end

        raw = slug.sub(%r{/\z}, '').split('/').last&.tr('_-', ' ')&.capitalize if raw.blank?
        disambiguate_name(raw)
      end

      def get_type
        clean_slug = slug.sub(%r{\A/}, '').sub(%r{/\z}, '')
        return 'Overview' if clean_slug.empty? || clean_slug == 'index'

        parts = clean_slug.split('/')

        PREFIX_TYPES.each do |prefix, builder|
          return builder.call(parts) if "#{clean_slug}/".start_with?(prefix)
        end

        crumbs = breadcrumb_parts
        # Breadcrumb is typically: ["Documentation", "Grafana Loki", "<Section>", ..., "<Page>"]
        if crumbs.present?
          crumbs[0]
        else
          parts.first.tr('_-', ' ').capitalize
        end
      end

      private

      def breadcrumb_parts
        @breadcrumb_parts ||= begin
          bc = at_css('.docs__breadcrumb')
          if bc
            # Extract text from each span after skipping "Documentation" and the product root link
            items = bc.css('> span').map { |s| s.content.squish }.reject(&:blank?)
            # Drop leading "Documentation" and product name ("Grafana", "Grafana Loki", etc.)
            items = items.drop(1) if items.first&.casecmp?('Documentation')
            items = items.drop(1) if items.length > 1 && items.first&.match?(/\AGrafana\b/i)
            items
          else
            []
          end
        end
      end

      GENERIC_NAMES = %w[
        overview introduction configuration installation reference
        examples example troubleshooting usage setup architecture
        components concepts glossary guides
      ].freeze

      def disambiguate_name(raw)
        clean_slug = slug.sub(%r{\A/}, '').sub(%r{/\z}, '')
        return "#{raw} (legacy)" if clean_slug.include?('/api-legacy/') && !raw.downcase.include?('legacy')
        return "#{raw} (CLI)" if clean_slug.start_with?('reference/cli/') && raw == 'convert'
        return "#{raw} (stdlib)" if clean_slug.start_with?('reference/stdlib/') && raw == 'convert'
        return 'Alerting notification template language' if clean_slug == 'alerting/configure-notifications/template-notifications/language'
        return 'Loki configuration parameters reference' if clean_slug == 'reference/loki-config-ref'
        return 'Troubleshoot log queries (READ) — Operations' if clean_slug == 'operations/troubleshooting/troubleshoot-query'
        return 'Deploy Grafana Mimir with Jsonnet and Tanka (Guide)' if clean_slug == 'set-up/jsonnet/deploy'

        crumbs = breadcrumb_parts
        parent = crumbs.length >= 2 ? crumbs[-2] : nil

        if clean_slug.start_with?('visualizations/simplified-exploration/traces/') &&
           %w[concepts determine\ your\ use\ case glossary investigate\ trends\ and\ spikes].include?(raw.downcase)
          return "Traces Drilldown: #{raw}"
        end

        if clean_slug.start_with?('visualizations/simplified-exploration/profiles/') &&
           %w[concepts determine\ your\ use\ case investigate\ trends\ and\ spikes].include?(raw.downcase)
          return "Profiles Drilldown: #{raw}"
        end

        # Disambiguate Tempo's overlapping architecture vs operations/setup pages
        if clean_slug.start_with?('reference-tempo-architecture/') &&
           %w[compaction deployment\ modes metrics-generator object\ storage].include?(raw.downcase)
          return "Architecture: #{raw}"
        end

        if clean_slug == 'operations/manage-advanced-systems/multitenancy' && raw == 'Enable multi-tenancy'
          return 'Enable multi-tenancy (Operations)'
        end

        return raw unless parent.present?

        if GENERIC_NAMES.include?(raw.downcase) && !raw.downcase.include?(parent.downcase)
          "#{parent}: #{raw}"
        else
          raw
        end
      end
    end
  end
end
