module Docs
  class Awscli
    class EntriesFilter < Docs::EntriesFilter
      def get_name
        return 'aws' if root_page?

        parts = subpath.split('/')
        if parts.length == 2 && parts[1] == 'index.html'
          parts[0]
        elsif parts.length == 2
          "#{parts[0]} #{parts[1].delete_suffix('.html')}"
        else
          subpath.delete_suffix('.html').tr('/', ' ')
        end
      end

      def get_type
        return 'CLI Reference' if root_page?

        service = subpath.split('/').first
        return service if Awscli::CORE_SUBCOMMAND_SERVICES.include?(service)

        case service[0].downcase
        when 'a'..'c'
          'Services: A–C'
        when 'd'..'i'
          'Services: D–I'
        when 'j'..'o'
          'Services: J–O'
        when 'p'..'r'
          'Services: P–R'
        when 's'
          'Services: S'
        else
          'Services: T–Z'
        end
      end

      def additional_entries
        return [] unless root_page?

        css('p[id^="option-"]').filter_map do |node|
          code = node.first_element_child
          next unless code && code.name == 'code'
          name = code.content.strip
          next if name.empty?
          [name, node['id'], 'CLI Reference']
        end
      end
    end
  end
end
