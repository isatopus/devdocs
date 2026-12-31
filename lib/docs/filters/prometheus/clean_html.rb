module Docs
  class Prometheus
    class CleanHtmlFilter < Filter
      def call
        h1 = at_css('main h1')
        content = at_css('.markdown-content')

        if content
          content.prepend_child("<h1>#{h1.inner_html.strip}</h1>") if h1
          @doc = content
        else
          @doc = at_css('main') || doc
        end

        css('script', 'style', 'link', 'button', 'a.header-auto-link', '.mantine-Blockquote-icon', 'svg').remove

        css('pre').each do |node|
          lines = node.css('.line')
          if lines.any?
            node.content = lines.map { |line| line.content.delete("\n") }.join("\n")
          else
            code = node.at_css('code')
            node.content = (code ? code.content : node.content).rstrip
          end

          lang = node['data-language']
          lang ||= node.at_css('code')&.[]('class')&.[](/language-(\w+)/, 1)
          node['data-language'] = lang if lang
        end

        css('div:not([class]):not([id])', 'span:not([class]):not([id])').each do |node|
          node.before(node.children).remove
        end

        css('*').each do |node|
          node.attributes.each_key do |name|
            next if name == 'class' && node['class'].start_with?('_note')
            node.remove_attribute(name) if %w(class style dir tabindex role target rel aria-label aria-hidden).include?(name) || name.start_with?('data-inherit', 'data-underline', 'data-order', 'data-with-border')
          end
        end

        doc
      end
    end
  end
end
