require 'cgi'

module Docs
  class KafkaClients
    class EntriesFilter < Docs::EntriesFilter
      TITLE_PREFIX = /\A(?:Package|Class|Interface|Annotation Interface|Annotation Type|Enum Class|Enum|Record Class|Record)\s+/
      AMBIGUOUS_CLASSES = {
        'org/apache/kafka/clients/admin/config' => 'admin.Config',
        'org/apache/kafka/common/config/config' => 'config.Config',
        'org/apache/kafka/clients/consumer/invalidoffsetexception' => 'consumer.InvalidOffsetException',
        'org/apache/kafka/common/errors/invalidoffsetexception' => 'errors.InvalidOffsetException',
        'org/apache/kafka/clients/consumer/offsetoutofrangeexception' => 'consumer.OffsetOutOfRangeException',
        'org/apache/kafka/common/errors/offsetoutofrangeexception' => 'errors.OffsetOutOfRangeException'
      }.freeze

      def get_name
        return AMBIGUOUS_CLASSES[slug.downcase] if AMBIGUOUS_CLASSES.key?(slug.downcase)

        name = at_css('.header > .title').content.strip
        name.delete!("\u200B")
        name.sub!(TITLE_PREFIX, '')
        name.sub!(/<.*/, '')
        name
      end

      def get_type
        return 'Packages' if slug.end_with?('package-summary')

        parts = slug.split('/')
        parts[0..-2].join('.')
      end

      def additional_entries
        entries = []
        seen = Set.new

        css('section.detail[id]').each do |node|
          raw_id = node['id']
          next unless raw_id&.include?('(')

          heading = node.at_css('h3')
          next unless heading

          member_name = heading.content.delete("\u200B").strip
          entry_name = format_member_signature(raw_id, member_name)
          next unless seen.add?(entry_name)

          entries << [entry_name, raw_id]
        end

        entries
      end

      private

      def format_member_signature(raw_id, member_name)
        decoded = CGI.unescape(raw_id)
        params_match = decoded.match(/\((.*)\)\z/)
        params = params_match ? params_match[1].strip : ''
        short_params = if params.empty?
                         ''
                       else
                         params.split(',').map { |param| simplify_type(param) }.join(', ')
                       end

        if decoded.start_with?('<init>(')
          "new #{name}(#{short_params})"
        else
          "#{name}.#{member_name}(#{short_params})"
        end
      end

      def simplify_type(param)
        param.strip.sub(/\A(?:[a-zA-Z0-9_]+\.)+/, '')
      end
    end
  end
end
