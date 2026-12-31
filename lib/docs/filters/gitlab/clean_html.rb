module Docs
  class Gitlab
    class CleanHtmlFilter < Filter
      def call
        # Remove top breadcrumb bar and mobile divider before the h1
        css('.gl-breadcrumbs, .open-sidebar, .gl-breadcrumb-overflow, hr.gl-border-t.lg\\:gl-hidden').remove
        css('[data-vue-app], [data-component="docs-feedback"], .feedback, .alert-icon').remove
        css('script, style, noscript, svg').remove
        css('.docs-codeblock-toolbar, .codeblock-toolbar, button.codeblock-copy-btn').remove
        css('a.anchor').remove

        # Remove top flex container that held breadcrumbs/sidebar toggle once emptied
        css('div.gl-flex.gl-min-h-5.gl-items-center.gl-my-6').remove

        # Simplify Hugo/Chroma code blocks for Prism
        css('.codeblock-wrapper, .highlight').each do |wrapper|
          next unless pre = wrapper.at_css('pre')
          code = pre.at_css('code')
          lang = code && (code['data-lang'] || code['class']&.[](/language-([\w-]+)/, 1))
          lang = nil if lang == 'plaintext' || lang == 'text' || lang == 'none'

          new_pre = doc.document.create_element('pre')
          new_pre['data-language'] = lang if lang.present?
          new_pre.content = (code || pre).text.sub(/\A\n/, '').sub(/\n+\z/, '')
          wrapper.replace(new_pre)
        end

        # Unwrap lightbox links around images
        css('a.js-lightbox').each do |link|
          link.replace(link.children)
        end

        # Unwrap wrapper div around h1 and strip redundant attributes
        if h1 = at_css('h1')
          h1.remove_attribute('id') if h1['id'] == 'skipTarget'
          h1.remove_attribute('class')
          h1.parent.replace(h1) if h1.parent && h1.parent.name == 'div' && h1.parent['class']&.include?('gl-pt-4')
        end

        # Replace bold utility spans with semantic <strong>
        css('span.gl-font-bold').each do |span|
          span.name = 'strong'
          span.remove_attribute('class')
        end

        # Trim noisy utility classes on preserved semantic containers
        css('.availability').each { |node| node['class'] = 'availability' }
        css('.availability ul').each { |node| node.remove_attribute('class') }
        css('.alert').each do |node|
          kept = node['class'].to_s.split.select { |c| c == 'alert' || c.start_with?('alert-type-') }
          node['class'] = kept.join(' ')
        end

        # Unwrap data-elastic-include wrapper while preserving content
        css('[data-elastic-include]').each do |node|
          node.replace(node.children)
        end

        # Clean up noisy attributes and utility classes
        css('[data-testid], [data-elastic-exclude], [data-ga-section], [data-tooltip], [data-pagefind-meta], [data-pagefind-weight], [data-pagefind-body]').each do |node|
          node.remove_attribute('data-testid')
          node.remove_attribute('data-elastic-exclude')
          node.remove_attribute('data-ga-section')
          node.remove_attribute('data-tooltip')
          node.remove_attribute('data-pagefind-meta')
          node.remove_attribute('data-pagefind-weight')
          node.remove_attribute('data-pagefind-body')
        end

        css('pre[tabindex]').each { |node| node.remove_attribute('tabindex') }
        css('img[loading], img[decoding]').each do |img|
          img.remove_attribute('loading')
          img.remove_attribute('decoding')
        end

        doc
      end
    end
  end
end
