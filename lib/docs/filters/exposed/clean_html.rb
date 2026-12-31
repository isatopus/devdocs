require 'cgi'
require 'json'
require 'set'

module Docs
  class Exposed
    class CleanHtmlFilter < Filter
      LANGUAGE_MAP = {
        'shell' => 'bash',
        'none' => nil,
        'toml' => nil
      }.freeze

      STRIP_ATTRIBUTES = %w(
        data-tooltip
        data-toc
        data-external
        data-anchors
        data-gtm
        data-disable-link-processing
        data-style
        data-title-width
        data-expandable
        data-comparing
        data-shortcut-switcher
        data-dark-src
        data-label-id
        rel
        target
      ).freeze

      STRIP_CLASSES = %w(
        code
        list
        _bullet
        _decimal
        list__item
        ijRowHead
        wide
      ).freeze

      def call
        css('.last-modified, .navigation-links').remove

        expand_micro_formats
        unwrap_tabs
        unwrap_code_comparers
        convert_code_blocks
        clean_asides
        clean_inline_elements
        clean_inline_icons
        clean_structure
        clean_attributes
        prune_unused_ids
        remove_empty_paragraphs

        doc
      end

      private

      def expand_micro_formats
        css('.micro-format[data-content]').each do |node|
          data = JSON.parse(node['data-content'])
          fragments = data['microFormat']
          if fragments.is_a?(Array) && !fragments.empty?
            node.remove_attribute('data-content')
            node.inner_html = fragments.join("\n")
          else
            node.remove
          end
        rescue JSON::ParserError
          node.remove
        end
      end

      def unwrap_tabs
        css('.tabs').each do |tabs|
          tabs.css('> .tabs__content').each do |tab|
            title = tab['data-title'].to_s.strip
            tab.prepend_child(%(<p class="tab-title"><b>#{escape_html(title)}</b></p>)) unless title.empty?
            tab.replace(tab.children)
          end
          tabs.replace(tabs.children)
        end
      end

      def unwrap_code_comparers
        css('.code-comparer').each do |comparer|
          comparer.css('.code-block').each do |block|
            title = block['data-title'].to_s.strip
            next if title.empty?

            block.before(%(<p class="code-title"><b>#{escape_html(title)}</b></p>))
            block.remove_attribute('data-title')
          end
          comparer.replace(comparer.children)
        end
      end

      def convert_code_blocks
        css('.code-block').each do |node|
          lang = node['data-lang'].to_s.downcase
          lang = LANGUAGE_MAP.fetch(lang, lang)
          content = dedent_code(node.text)

          pre = doc.document.create_element('pre')
          pre['data-language'] = lang unless lang.nil? || lang.empty?
          code = doc.document.create_element('code')
          code.content = content
          pre.add_child(code)

          node.replace(pre)
        end
      end

      def dedent_code(text)
        lines = text.gsub("\r\n", "\n").lines
        lines.shift while lines.first && lines.first.strip.empty?
        lines.pop while lines.last && lines.last.strip.empty?
        return '' if lines.empty?

        indent = lines.reject { |line| line.strip.empty? }
                      .map { |line| line[/\A */].length }
                      .min || 0
        lines.map { |line| line.sub(/\A {0,#{indent}}/, '') }.join.rstrip
      end

      def clean_asides
        css('aside.prompt').each do |aside|
          title = aside['data-title'].to_s.strip
          aside.remove_attribute('data-title')
          aside.remove_attribute('class')
          aside.prepend_child(%(<h4>#{escape_html(title)}</h4>)) unless title.empty?
        end
      end

      def clean_inline_elements
        css('span.filepath').each { |node| node.name = 'code'; node.remove_attribute('class') }
        css('span.emphasis').each { |node| node.name = 'em'; node.remove_attribute('class') }
        css('span.control').each { |node| node.name = 'b'; node.remove_attribute('class') }
      end

      def clean_inline_icons
        css('img[class*="inline-icon"]').each do |img|
          img['class'] = 'inline-icon'
        end
      end

      def clean_structure
        css('.table-wrapper, section.chapter, section.procedure-steps').each do |node|
          node.replace(node.children)
        end
      end

      def clean_attributes
        css('*').each do |node|
          STRIP_ATTRIBUTES.each { |attr| node.remove_attribute(attr) }

          if node['class']
            kept = node['class'].split - STRIP_CLASSES
            if kept.empty?
              node.remove_attribute('class')
            else
              node['class'] = kept.join(' ')
            end
          end
        end
      end

      def prune_unused_ids
        referenced = Set.new
        css('a[href^="#"]').each do |link|
          fragment = link['href'].delete_prefix('#')
          referenced << fragment unless fragment.empty?
        end

        css('p[id], b[id], code[id], ul[id], ol[id], li[id], dl[id], dd[id], aside[id], table[id], tr[id], td[id], th[id], span[id], a[id]').each do |node|
          node.remove_attribute('id') unless referenced.include?(node['id'])
        end
      end

      def remove_empty_paragraphs
        css('p').each do |p|
          p.remove if p.content.strip.empty? && p.css('img').empty?
        end
      end

      def escape_html(str)
        CGI.escapeHTML(str)
      end
    end
  end
end
