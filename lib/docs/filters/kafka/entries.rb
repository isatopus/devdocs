module Docs
  class Kafka
    class EntriesFilter < Docs::EntriesFilter
      PAGE_NAMES = {
        'design' => 'Design Overview',
        'streams/introduction' => 'Streams Introduction',
        'streams/quickstart' => 'Streams Quick Start'
      }.freeze

      CONFIG_LABELS = {
        'Broker Configs' => 'Broker',
        'Topic Configs' => 'Topic',
        'Group Configs' => 'Group',
        'Producer Configs' => 'Producer',
        'Consumer and Share Consumer Configs' => 'Consumer',
        'Kafka Connect Configs' => 'Connect',
        'Kafka Streams Configs' => 'Streams',
        'Admin Configs' => 'Admin',
        'MirrorMaker Configs' => 'MirrorMaker',
        'Tiered Storage Configs' => 'Tiered Storage'
      }.freeze

      def get_name
        PAGE_NAMES[slug.chomp('/')] || at_css('h1')&.content&.strip || slug.split('/').last.titleize
      end

      def get_type
        return 'Apache Kafka' if root_page?

        breadcrumbs = @doc.parent&.css('.breadcrumb-item')&.map { |el| el.content.strip } || []
        if breadcrumbs.length >= 2 && breadcrumbs[1] != 'AK 4.4.X'
          breadcrumbs[1]
        else
          slug.split('/').first&.titleize || 'Apache Kafka'
        end
      end

      def additional_entries
        return [] if root_page?

        entries = []
        seen = Set.new([name.downcase])
        label = CONFIG_LABELS[name]

        css('ul.config-list > li > h4').each do |node|
          text = node.content.strip
          next if text.empty?

          id = node.at_css('a[id]')&.[]('id') || node['id']
          next if id.nil? || id.empty?

          entry_name = label ? "#{text} (#{label})" : text
          key = entry_name.downcase
          next if seen.include?(key)

          seen.add(key)
          entries << [entry_name, id, name]
        end

        entries
      end
    end
  end
end
