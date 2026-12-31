module Docs
  class Exposed
    class EntriesFilter < Docs::EntriesFilter
      TYPE_MAP = {
        'Deep Dive into DSL' => 'DSL',
        'Deep Dive into DAO' => 'DAO',
        'Schemas///Data types' => 'Data types'
      }.freeze

      TOP_LEVEL_TYPES = {
        'about.html' => 'Overview',
        'frequently-asked-questions.html' => 'Overview',
        'adding-dependencies.html' => 'Get started',
        'migrations.html' => 'Schemas',
        'spring-boot-integration.html' => 'Tools'
      }.freeze

      NAME_OVERRIDES = {
        'about.html' => 'About',
        'tutorial-get-started-with-exposed.html' => 'Get started with Exposed (DSL)',
        'dsl-table-types.html' => 'Table types (DSL)',
        'dao-table-types.html' => 'Table types (DAO)',
        'dsl-crud-operations.html' => 'CRUD operations (DSL)',
        'dao-crud-operations.html' => 'CRUD operations (DAO)'
      }.freeze

      SKIP_HEADINGS = %w(
        prerequisites
        summary
        overview
        basic\ usage
        next\ steps
        see\ also
        examples
        example
        conclusion
        more\ info
        learn\ more
        releases\ and\ contribution
      ).freeze

      def get_name
        return NAME_OVERRIDES[subpath] if NAME_OVERRIDES.key?(subpath)

        title = doc.document.at_css('body')&.attr('data-main-title')&.squish
        title.presence || at_css('h1')&.content&.squish || super
      end

      def get_type
        return TOP_LEVEL_TYPES[subpath] if TOP_LEVEL_TYPES.key?(subpath)

        breadcrumbs = doc.document.at_css('body')&.attr('data-breadcrumbs').to_s.strip
        return TYPE_MAP[breadcrumbs] if TYPE_MAP.key?(breadcrumbs)

        breadcrumbs.split('///').last.presence || 'Overview'
      end

      def additional_entries
        return [] if root_page? || subpath == 'frequently-asked-questions.html'

        page_name = get_name
        css('h2[id]').filter_map do |node|
          text = node.content.squish
          next if text.empty? || SKIP_HEADINGS.include?(text.downcase)

          # Keep short section names scoped to their parent page so every entry
          # in the index is unambiguous and unique.
          entry_name = "#{page_name}: #{text}"
          [entry_name, node['id'], get_type]
        end
      end
    end
  end
end
