require 'json'

module Docs
  class Elasticsearch < UrlScraper
    self.name = 'Elasticsearch'
    self.slug = 'elasticsearch'
    self.type = 'simple'
    self.release = '9.6.0'
    self.base_url = 'https://www.elastic.co/docs/reference/'
    self.root_path = 'elasticsearch'
    self.links = {
      home: 'https://www.elastic.co/elasticsearch',
      code: 'https://github.com/elastic/elasticsearch'
    }

    # Extract BreadcrumbList JSON-LD from <head> before ContainerFilter drops <head>,
    # and strip Elastic's 7,500-link shared sidebar on non-root pages before core clean_html /
    # normalize_urls / internal_urls scan every <a> tag (the root page already lists all
    # scoped pages in nav#pages-nav).
    class StripNavFilter < Filter
      def call
        extract_breadcrumbs
        unless subpath == 'elasticsearch'
          css('aside.sidebar', 'nav#pages-nav', 'nav#secondary-nav', 'nav#toc-nav', 'header', 'footer').remove
        end
        doc
      end

      private

      def extract_breadcrumbs
        meta = doc.at_css('meta[data-pagefind-meta="breadcrumbs[content]"]')
        return unless meta && meta['content'].present?

        parsed = JSON.parse(meta['content'])
        items = parsed['itemListElement']
        result[:es_breadcrumbs] = items.map { |item| item['name'].to_s.strip } if items.is_a?(Array)
      rescue JSON::ParserError
        nil
      end
    end

    html_filters.insert_before 'container', 'elasticsearch/strip_nav'
    html_filters.push 'elasticsearch/clean_html', 'elasticsearch/entries'

    # Scope strictly to the core Elasticsearch developer reference (~524 pages):
    # - Overview and core reference pages (jvm-settings, roles, security-privileges,
    #   columnar, cluster-state-encryption-key, elasticsearch-audit-events)
    # - Mapping reference (field data types, metadata fields, mapping parameters)
    # - REST APIs guides & conventions
    # - Index settings, cluster/node configuration reference, ILM actions, CLI tools
    # - Query DSL, Aggregations, Text analysis, and Ingest processors
    # Excludes massive peripheral sections in Elastic's shared sidebar (clients, curator,
    # plugins, beats, logstash, kibana, elastic-cli, fleet, integrations, esql, sql, etc.).
    options[:trailing_slash] = false
    options[:only_patterns] = [
      %r{\Aelasticsearch\z},
      %r{\Aelasticsearch/(?:jvm-settings|roles|security-privileges|columnar|cluster-state-encryption-key|elasticsearch-audit-events)\z},
      %r{\Aelasticsearch/(?:mapping-reference|rest-apis|index-settings|configuration-reference|index-lifecycle-actions|command-line-tools)(?:/|\z)},
      %r{\Aquery-languages/query-dsl(?:/|\z)},
      %r{\Aaggregations(?:/|\z)},
      %r{\Atext-analysis(?:/|\z)},
      %r{\Aingest-processor(?:/|\z)}
    ]
    options[:skip_patterns] = [
      /\.md\z/
    ]

    # https://github.com/elastic/elasticsearch/blob/main/LICENSE.txt
    options[:attribution] = <<-HTML
      &copy; Elasticsearch B.V.<br>
      Elasticsearch is available under the AGPL-3.0, Elastic License 2.0, and SSPL.<br>
      Documentation copyright Elasticsearch B.V.
    HTML

    def get_latest_version(opts)
      get_latest_github_release('elastic', 'elasticsearch', opts).delete_prefix('v')
    end
  end
end
