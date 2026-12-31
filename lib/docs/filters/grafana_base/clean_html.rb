module Docs
  class GrafanaBase
    class CleanHtmlFilter < Filter
      LANGUAGES = {
        'promql' => 'text',
        'logql' => 'text',
        'traceql' => 'text',
        'river' => 'hcl',
        'alloy' => 'hcl',
        'shell' => 'bash',
        'sh' => 'bash',
        'console' => 'bash',
        'zsh' => 'bash',
        'yml' => 'yaml',
        'golang' => 'go',
        'js' => 'javascript',
        'ts' => 'typescript',
        'plaintext' => 'text',
        'txt' => 'text',
        'log' => 'text',
        'pattern' => 'text',
        'kv' => 'text',
        'none' => 'text'
      }.freeze

      def call
        article = at_css('#doc-article-text')
        @doc = article if article

        # Promote lazy-loaded images (data-src -> src) so DevDocs' images filter can inline them
        css('img[data-src]').each do |img|
          if img['src'].blank?
            src = img['data-src'].to_s
            img['src'] = src.start_with?('/') ? "https://grafana.com#{src}" : src
          end
          img.remove_attribute('data-src')
        end

        # Remove non-content chrome, edition badges, navigation arrows, feedback widgets, and scripts
        css(
          'script',
          'style',
          'noscript',
          '.docs__breadcrumb',
          '.docs-labels',
          '.docs__feedback',
          '.lang-toolbar',
          '.lang-toolbar__mini',
          '.code-clipboard',
          '.print-hidden',
          '.docs-toc',
          '.heading-anchor',
          'button[aria-label*="Copy"]',
          'button[aria-label*="copy"]'
        ).remove

        # Normalize code blocks: preserve language on <pre data-language="..."> and unwrap wrappers
        css('.code-snippet').each do |node|
          pre = node.at_css('pre')
          if pre
            code = pre.at_css('code')
            if code
              lang_class = code['class'].to_s[/language-([\w+-]+)/, 1]
              lang = normalize_language(lang_class)
              pre['data-language'] = lang if lang
              pre.content = code.content
            else
              pre.content = pre.content
            end
            pre.remove_attribute('class')
            pre.remove_attribute('data-expanded')
            node.replace(pre)
          else
            node.replace(node.children)
          end
        end

        # Also normalize any standalone <pre><code> blocks outside .code-snippet
        css('pre').each do |pre|
          code = pre.at_css('code')
          if code && pre['data-language'].blank?
            lang_class = code['class'].to_s[/language-([\w+-]+)/, 1]
            lang = normalize_language(lang_class)
            pre['data-language'] = lang if lang
            pre.content = code.content
          end
          pre.remove_attribute('class')
          pre.remove_attribute('data-expanded')
        end

        # Convert Grafana admonition callouts into DevDocs-style _note blocks
        css('.admonition').each do |node|
          kind = node['class'].to_s[/admonition-([\w-]+)/, 1]
          node['class'] = case kind
                          when 'warning', 'caution', 'danger', 'error'
                            '_note _note-orange'
                          else
                            '_note'
                          end
          if (bq = node.at_css('> blockquote'))
            bq.replace(bq.children)
          end
          if (title = node.at_css('p.title'))
            title.name = 'strong'
            title.remove_attribute('class')
            title.content = "#{title.content.strip}: "
            if (next_p = node.at_css('p'))
              next_p.prepend_child(title)
            end
          end
        end

        # Clean up Alpine/Hugo interactive attributes and Tailwind utility classes
        css('*').each do |node|
          node.remove_attribute('class') unless node['class'].try(:start_with?, '_')
          node.attributes.each_key do |name|
            if name.start_with?('x-', 'x3-', '@', ':') || %w[data-bcstart data-counter data-expanded role aria-label].include?(name)
              node.remove_attribute(name)
            end
          end
        end

        # Unwrap plain layout divs
        css('div:not([class])').each do |node|
          node.replace(node.children)
        end

        doc
      end

      private

      def normalize_language(lang)
        return nil if lang.blank?
        key = lang.downcase
        LANGUAGES.fetch(key, key)
      end
    end
  end
end
