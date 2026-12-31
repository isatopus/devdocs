module Docs
  class Elasticsearch
    class CleanHtmlFilter < Filter
      def call
        content = at_css('article#markdown-content') || at_css('main') || doc
        @doc = content

        css('input#pages-nav-hamburger', 'applies-to-popover', 'script', 'style', 'link', 'noscript', 'button', 'svg').remove

        unwrap('section#elastic-docs-v3')
        unwrap('div.table-wrapper')
        unwrap('a[href^="javascript:"]')

        # Promote anchor IDs from headerlink anchors to heading elements and unwrap the links
        css('h1, h2, h3, h4, h5, h6').each do |heading|
          anchor = heading.at_css('a.headerlink')
          next unless anchor

          href = anchor['href']
          if heading['id'].blank? && href&.start_with?('#')
            heading['id'] = href.delete_prefix('#')
          end
          anchor.before(anchor.children).remove
        end

        # Make code callout markers visible inline to match the <ol class="code-callouts"> list below
        css('span.code-callout[data-index]').each do |node|
          node.replace(" (#{node['data-index']})")
        end

        # Clean code blocks (merging multiple apiheader/body <code> tags cleanly inside <pre>)
        css('pre').each do |pre|
          codes = pre.css('code')
          lang = nil

          if codes.any?
            parts = []
            codes.each do |code|
              code_lang = code['class']&.[](/language-([\w+-]+)/, 1)
              if code_lang == 'apiheader'
                parts << '' if parts.any?
              elsif code_lang && lang.nil?
                lang = code_lang
              end
              parts << code.content.strip
            end
            text = parts.join("\n").strip
            lang ||= codes.first['class']&.[](/language-([\w+-]+)/, 1)
          else
            text = pre.content.strip
          end

          unless lang
            highlight = pre.ancestors('div').find { |d| d['class']&.match?(/\bhighlight-([\w+-]+)/) }
            lang = highlight['class'][/\bhighlight-([\w+-]+)/, 1] if highlight
          end

          pre.content = text
          pre['data-language'] = lang if lang && lang != 'apiheader' && lang != 'default'
        end

        # Unwrap highlight wrapper divs
        css('div.highlight').each { |node| node.before(node.children).remove }
        css('div[class^="highlight-"]').each { |node| node.before(node.children).remove }

        # Convert Elastic admonitions to semantic <blockquote> styled cleanly by _simple.scss
        css('div.admonition').each do |node|
          title = node.at_css('.admonition-title')&.content&.strip
          body = node.at_css('.admonition-content')
          blockquote = doc.document.create_element('blockquote')
          blockquote.add_child("<h4>#{CGI.escapeHTML(title)}</h4>") if title.present?
          if body
            blockquote.add_child(body.children)
          else
            blockquote.add_child(node.children)
          end
          node.replace(blockquote)
        end

        # Clean collapsible dropdowns
        css('details.dropdown').each do |details|
          details.css('.dropdown-title__icon').remove
          details.css('.dropdown-title__container, .dropdown-title__summary-text').each do |el|
            el.before(el.children).remove
          end
        end

        # Remove empty paragraphs (e.g., left behind after removing applies-to-popover)
        css('p').each do |p|
          p.remove if p.children.all? { |c| c.text? && c.content.strip.empty? }
        end

        # Remove empty wrapper elements
        css('div:not([class]):not([id])', 'span:not([class]):not([id])').each do |node|
          node.before(node.children).remove
        end

        # Strip noisy attributes
        css('*').each do |node|
          node.attributes.each_key do |name|
            next if name == 'id' || name == 'href' || name == 'src' || name == 'alt' ||
                    name == 'title' || name == 'colspan' || name == 'rowspan' ||
                    name == 'data-language' || name == 'start' || name == 'type'
            next if name == 'class' && node['class'] == 'code-callouts'
            node.remove_attribute(name)
          end
        end

        doc
      end

      private

      def unwrap(selector)
        css(selector).each { |node| node.before(node.children).remove }
      end
    end
  end
end
