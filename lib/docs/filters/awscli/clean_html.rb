require 'set'

module Docs
  class Awscli
    class CleanHtmlFilter < Filter
      REFERENCE_HTTP_PREFIX = 'http://docs.aws.amazon.com/cli/latest/reference/'.freeze
      REFERENCE_HTTPS_PREFIX = 'https://docs.aws.amazon.com/cli/latest/reference/'.freeze

      def call
        css('.headerlink', 'hr').remove

        # Remove the Sphinx breadcrumb line (e.g. "[ aws . s3 ]")
        if (first_p = doc.at_css('> p')) && first_p.text.strip.match?(/\A\[\s*aws(?:\s*\.\s*[\w-]+)*\s*\]\z/)
          first_p.remove
        end

        # Normalize reference links before InternalUrlsFilter runs:
        # upgrade http:// to https:// and append index.html to trailing-slash service URLs
        css('a[href]').each do |link|
          href = link['href']
          if href.start_with?(REFERENCE_HTTP_PREFIX)
            href = REFERENCE_HTTPS_PREFIX + href.delete_prefix(REFERENCE_HTTP_PREFIX)
          end
          if href.start_with?(REFERENCE_HTTPS_PREFIX)
            href = href.sub(%r{\A(#{Regexp.escape(REFERENCE_HTTPS_PREFIX)}[^/]+/)(\#|\z)}, '\1index.html\2')
          end
          link['href'] = href
        end

        # Add stable ids to option paragraphs on root/service/command pages
        seen_ids = Set.new
        css('#global-options > p, #options > p').each do |node|
          code = node.first_element_child
          next unless code && code.name == 'code'
          text = code.content.strip
          next unless text.match?(/\A--?[a-z0-9-]+\z/)
          id = "option-#{text.sub(/\A-+/, '')}"
          next unless seen_ids.add?(id)
          node['id'] ||= id
        end

        # Preserve empty Sphinx anchor spans by forwarding their id to the next element
        css('span[id]:empty').each do |node|
          target = node.next_element
          if target
            if target['class']&.include?('heading-wrapper') && (heading = target.at_css('h1, h2, h3, h4, h5, h6'))
              heading['id'] ||= node['id']
            else
              target['id'] ||= node['id']
            end
          end
          node.remove
        end

        # Unwrap Sphinx heading wrappers
        css('.heading-wrapper').each do |node|
          node.before(node.children).remove
        end

        # Unwrap section divs while preserving section ids on their heading
        css('div.section').each do |node|
          if node['id'] && (first_el = node.first_element_child)
            first_el['id'] ||= node['id']
          end
          node.before(node.children).remove
        end

        # Keep Available Services and Available Commands lists (unlike sphinx/clean_html)
        css('.toctree-wrapper').each do |node|
          node.before(node.children).remove
        end
        css('li[class^="toctree-"]').each do |node|
          node.remove_attribute('class')
        end

        # Convert Sphinx admonitions into blockquotes styled by _simple.scss
        css('.admonition').each do |node|
          node.name = 'blockquote'
          node.remove_attribute('class')
          if (title = node.at_css('.admonition-title'))
            title.name = 'h4'
            title.remove_attribute('class')
          end
        end

        # Normalize highlighted code blocks
        css('div[class*="highlight-"]').each do |node|
          pre = node.at_css('pre')
          next unless pre
          code_text = pre.content
          pre.content = code_text
          stripped = code_text.lstrip
          pre['data-language'] = stripped.start_with?('{', '[') ? 'json' : 'bash'
          node.replace(pre)
        end

        # Normalize inline tags and strip redundant Sphinx classes
        css('tt', 'em.xref').each do |node|
          node.name = 'code'
        end

        css('span.pre', 'span.std').each do |node|
          node.before(node.children).remove
        end

        css('code', 'a.reference', 'p.first', 'p.last').each do |node|
          node.remove_attribute('class')
        end

        css('h1').each do |node|
          node.content = node.content.strip
        end

        doc
      end
    end
  end
end
