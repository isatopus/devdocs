module Docs
  class Gitlab < UrlScraper
    self.abstract = true
    self.type = 'gitlab'

    html_filters.push 'gitlab/entries', 'gitlab/clean_html'

    options[:container] = '.main-content .docs-content'
    options[:trailing_slash] = true
    options[:skip_patterns] = [
      /\/img\//,
      /\.(?:png|jpe?g|gif|svg|webp|pdf)\z/i
    ]

    # https://docs.gitlab.com/ links CC BY-SA 4.0 in the site footer
    options[:attribution] = <<-HTML
      &copy; GitLab Inc.<br>
      Licensed under the Creative Commons Attribution-ShareAlike 4.0 International License (CC BY-SA 4.0).
    HTML

    def initial_paths
      xml = Request.run('https://docs.gitlab.com/en-us/sitemap.xml', request_options).body
      prefix = base_url.to_s
      paths = xml.scan(%r{<loc>(#{Regexp.escape(prefix)}[^<]*)</loc>}).flatten.map do |url|
        url.delete_prefix(prefix)
      end
      paths.reject! { |path| self.class.options[:skip_patterns]&.any? { |pat| path =~ pat } }
      paths
    end

    private

    def request_options
      super.merge(timeout: 60, connecttimeout: 15)
    end
  end
end
