module Docs
  class KafkaClients
    class CleanHtmlFilter < Filter
      def call
        if root_page?
          at_css('h1').content = "Kafka Clients #{release} Documentation"
          filter_root_packages
        end

        css('.header > h1').each do |node|
          node.parent.before(node).remove
        end

        css('.header .sub-title', 'hr', '.table-tabs', '.copy').remove

        # Unwrap Javadoc 21+ horizontal-scroll containers
        css('div.horizontal-scroll').each do |node|
          node.replace(node.children)
        end

        # Fix ul sections that contain summaries or tables
        css('ul').each do |node|
          node.css('section').each do |subnode|
            node.add_previous_sibling(subnode)
          end
        end

        css('ul.summary-list').each do |node|
          node.css('li').each do |subnode|
            subnode.name = 'div'
          end
          node.name = 'div'
        end

        # Add syntax highlighting to code blocks
        css('pre > code').each do |node|
          node.parent['class'] = 'lang-java'
          node.parent['data-language'] = 'java'
        end

        # Add syntax highlighting to class and member signatures
        css('.type-signature, .member-signature').each do |node|
          node.inner_html = node.inner_html.gsub("\u200B", '')
          node.name = 'pre'
          node['class'] = 'lang-java'
          node['data-language'] = 'java'

          node.css('span').each do |subnode|
            subnode.name = 'code'
          end
        end

        # Convert Javadoc pseudo-tables (divs) to real tables
        if root_page?
          css('div.caption').each do |node|
            node.name = 'h2'
            node.content = node.content.strip
          end
        else
          css('div.caption').remove
        end

        css('.two-column-summary > .col-constructor-name').add_class('col-first')
        css('.two-column-summary, .three-column-summary, .four-column-summary').each do |table|
          table.name = 'table'
          tr = nil
          table.css('div.col-first, div.col-second, div.col-last').each do |td|
            if td.classes.include?('col-first')
              table.add_child('<tr>')
              tr = table.last_element_child
            end
            next unless tr

            td.name = td.classes.include?('table-header') ? 'th' : 'td'
            td.remove_attribute('class')
            tr.add_child(td.remove)
          end
        end

        # Remove empty list wrappers left behind after moving sections
        css('ul.member-list, ul.summary-list').each do |node|
          node.remove if node.children.all? { |child| child.text? && child.text.strip.empty? }
        end

        doc
      end

      private

      def filter_root_packages
        table = at_css('#all-packages-table .summary-table')
        return unless table

        keep = false
        table.element_children.each do |child|
          next if child.classes.include?('table-header')

          if child.classes.include?('col-first')
            link = child.at_css('a[href]')
            href = link ? link['href'].to_s : ''
            keep = href.start_with?('org/apache/kafka/clients/', 'org/apache/kafka/common/')
            child.remove unless keep
          elsif child.classes.include?('col-last')
            child.remove unless keep
          end
        end
      end
    end
  end
end
