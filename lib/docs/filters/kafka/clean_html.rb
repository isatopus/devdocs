module Docs
  class Kafka
    class CleanHtmlFilter < Filter
      def call
        css('header.article-meta').remove
        css('.td-page-meta__lastmod').remove
        css('.td-page-meta').remove
        css('.td-toc').remove
        css('.td-content-after-header').remove
        css('button').remove

        # Unwrap Chroma/Hugo syntax highlight containers and normalize pre tags
        css('div.highlight').each do |node|
          pre = node.at_css('pre')
          next unless pre

          code = pre.at_css('code')
          lang = code&.[]('data-lang') || code&.[]('class')&.[](/language-(\w+)/, 1)
          pre['data-language'] = lang if lang && !lang.empty?
          pre.content = code ? code.content : pre.content
          pre.remove_attribute('tabindex')
          pre.remove_attribute('style')
          node.replace(pre)
        end

        # Clean plain pre tags
        css('pre').each do |pre|
          next if pre['data-language']

          code = pre.at_css('code')
          if code && code['class'] =~ /language-(\w+)/
            pre['data-language'] = Regexp.last_match(1)
          end
          pre.remove_attribute('tabindex')
          pre.remove_attribute('style')
        end

        # Remove empty anchor wrappers used by Hugo heading links while keeping ids on headings or anchors
        css('h1, h2, h3, h4, h5, h6').each do |heading|
          heading.css('a.td-heading-self-link, a.header-link').remove
        end

        # Preserve anchor ids on config list items cleanly
        css('ul.config-list > li > h4').each do |h4|
          anchors = h4.css('a[id]')
          next if anchors.empty?

          h4['id'] ||= anchors.first['id']
          anchors.each do |a|
            if a.content.strip.empty?
              a.remove
            else
              a.remove_attribute('href')
              a.replace(a.children)
            end
          end
        end

        # Remove empty section-index panel line on overview pages
        css('.section-index hr.panel-line').remove

        # Replace embedded YouTube iframes (and inline-styled wrappers) with plain links
        css('iframe').each do |iframe|
          src = iframe['src'].to_s
          wrapper = iframe.ancestors('div').find { |d| d['class']&.include?('d-flex') } || iframe.parent || iframe
          if src =~ %r{youtube\.com/embed/([\w-]+)}
            video_url = "https://www.youtube.com/watch?v=#{Regexp.last_match(1)}"
            wrapper.replace(%(<p><a href="#{video_url}">Watch on YouTube</a></p>))
          else
            wrapper.remove
          end
        end

        # Fix broken template placeholders and legacy .html relative links
        css('a[href]').each do |a|
          href = a['href']
          href = href.gsub('%7B%7Bversion%7D%7D', '44') if href.include?('%7B%7Bversion%7D%7D')
          if href.start_with?('.', '/') && !href.start_with?('//')
            href = href.sub(%r{\.html(?=/|#|\z)}, '')
          end
          a['href'] = href
        end

        # Clean any remaining inline style attributes
        css('[style]').each { |node| node.remove_attribute('style') }

        doc
      end
    end
  end
end
