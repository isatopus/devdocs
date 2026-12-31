require 'json'

module Docs
  class Exposed < UrlScraper
    self.name = 'Exposed'
    self.slug = 'exposed'
    self.type = 'exposed'
    self.release = '1.6.2'
    self.base_url = 'https://www.jetbrains.com/help/exposed/'
    self.root_path = 'home.html'
    self.links = {
      home: 'https://www.jetbrains.com/help/exposed/home.html',
      code: 'https://github.com/JetBrains/Exposed'
    }

    html_filters.push 'exposed/entries', 'exposed/clean_html'

    options[:container] = 'article'
    options[:only_patterns] = [/\A[\w-]+\.html\z/]
    options[:skip] = %w(
      contributing.html
    )
    options[:skip_link] = ->(link) { link['data-external'] == 'true' }

    # https://github.com/JetBrains/Exposed/blob/main/LICENSE.txt
    options[:attribution] = <<-HTML
      &copy; 2000&ndash;2026 JetBrains s.r.o.<br>
      Licensed under the Apache License, Version 2.0.
    HTML

    def get_latest_version(opts)
      get_latest_github_release('JetBrains', 'Exposed', opts)
    end

    def initial_paths
      @initial_paths ||= begin
        response = request_one(url_for('HelpTOC.json'))
        raise "Failed to fetch HelpTOC.json (#{response.code}): #{response.url}" unless response.success?

        data = JSON.parse(response.body)
        pages = data.dig('entities', 'pages') || {}
        pages.values
             .filter_map { |page| page['url'] }
             .select { |url| url.end_with?('.html') && !url.start_with?('http') && url != root_path }
             .reject { |url| self.class.options[:skip].include?(url) }
             .uniq
      end
    end

    private

    def process_response?(response)
      return false unless super
      response.body !~ /<title[^>]*>404:/i
    end

    # Rename <div class="code-block"> to <pre> before core clean_html runs,
    # otherwise whitespace and newlines inside code blocks get collapsed.
    def parse(response)
      response.body.gsub!(%r{<div(\s+class="code-block"[^>]*)>(.*?)</div>}m, '<pre\1>\2</pre>')
      super
    end
  end
end
