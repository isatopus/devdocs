module Docs
  class Mongodb
    class CleanHtmlFilter < Filter
      def call
        # Remove chrome, navigation, feedback, copy buttons, templates
        css(
          'nav[aria-label="Breadcrumbs"]',
          '[class*="copy-page-markdown-button"]',
          '[class*="copyMarkdownButton"]',
          '[class*="internal-page-nav"]',
          '[data-testid="feedback-container"]',
          '[class*="dismissible"]',
          'template',
          'button',
          'script',
          'style',
          'noscript',
          'iframe'
        ).remove

        # Unwrap heading row containers that only held h1 + copy button
        css('[class*="heading_copyMarkdownRow"]').each do |node|
          node.replace(node.children)
        end

        # Promote permalink anchor IDs onto their heading, then drop permalink links
        css('a.headerlink').each do |link|
          heading = link.parent
          buffer = link.at_css('[id]')
          id = buffer ? buffer['id'] : link['href']&.delete_prefix('#')
          if heading && heading.name.match?(/\Ah[1-6]\z/) && id && !id.empty? && heading['id'].nil?
            heading['id'] = id
          end
          link.remove
        end

        # Remove screen-reader-only permalink status spans
        css('span[role="status"][class*="visuallyHidden"]').remove

        # Remove decorative SVGs (icons, buttons, copy/caret/arrow glyphs)
        css('svg').remove

        # Normalize code blocks: LeafyGreen renders each line inside CodeLines _row / _content spans
        css('pre').each do |pre|
          rows = pre.css('[class*="CodeLines-module"][class*="_row"]')
          code_text = if rows.any?
            rows.map do |row|
              content = row.at_css('[class*="_content"]') || row
              content.text
            end.join("\n")
          else
            pre.text
          end

          code_text = code_text.sub(/\A\n+/, '').sub(/\n+\z/, '')
          lang = detect_language(pre, code_text)

          code_node = doc.document.create_element('code')
          code_node.content = code_text

          new_pre = doc.document.create_element('pre')
          new_pre['data-language'] = lang if lang
          new_pre.add_child(code_node)

          # Unwrap outer CodeBlock container div so we don't leave extra nested wrappers
          wrapper = pre.parent
          if wrapper && wrapper['class'].to_s.include?('CodeBlock-module')
            wrapper.replace(new_pre)
          else
            pre.replace(new_pre)
          end
        end

        # Convert callouts/admonitions to clean semantic blockquotes
        css('[class*="Callout-module"][class*="_callout"], [class*="admonition_base"]').each do |box|
          header = box.at_css('[class*="Callout-module"][class*="_header"]')
          if header
            strong = doc.document.create_element('strong', header.text.strip)
            p = doc.document.create_element('p')
            p.add_child(strong)
            header.replace(p)
          end
          box.name = 'blockquote'
        end

        # Clean up footnote back-link artifacts
        css('[class*="footnote_backLink"]').each do |el|
          el.content = '↩' if el.text.strip.empty?
        end

        # Preserve std-label / ref-target anchor IDs (strip classes/styles only)
        css('span[class*="ref-target_anchor"]').each do |span|
          span.remove_attribute('class')
        end

        # Strip verbose React/CSS module attributes from remaining elements
        css('*').each do |el|
          el.remove_attribute('class') unless el.name == 'pre'
          el.remove_attribute('style')
          el.remove_attribute('tabindex')
          el.remove_attribute('data-rac')
          el.remove_attribute('data-viaid')
          el.remove_attribute('data-display')
          el.remove_attribute('data-react-aria-pressable')
          el.remove_attribute('data-orientation')
          el.remove_attribute('data-variant')
          el.remove_attribute('data-testid')
          el.remove_attribute('data-single-line')
        end

        # Remove empty <section> or <div> wrappers left behind
        css('section').each do |sec|
          sec.replace(sec.children) if sec['id'].nil?
        end

        # Remove empty <p> / <div> / <span> elements without id or meaningful children
        css('div, p').each do |el|
          el.remove if el['id'].nil? && el.children.empty? && el.text.strip.empty?
        end

        doc
      end

      private

      def detect_language(pre, text)
        cls = [pre['class'], pre.parent&.[]('class'), pre.at_css('code')&.[]('class')].compact.join(' ')
        if cls =~ /language-([a-z0-9]+)/i
          return Regexp.last_match(1).downcase
        end
        if text =~ /\A\s*(?:db\.|use\s+|var\s+|let\s+|const\s+|rs\.|sh\.|function\s+|\/\/)/
          'javascript'
        elsif text =~ /\A\s*[\{\[]/
          'json'
        end
      end
    end
  end
end
