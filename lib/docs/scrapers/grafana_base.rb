module Docs
  class GrafanaBase < UrlScraper
    self.abstract = true
    self.type = 'grafana'

    # Keep full document until internal_urls finishes so links in the sidebar (.docs__menu)
    # are discovered; grafana_base/clean_html narrows @doc down to #doc-article-text afterward.
    html_filters.push 'grafana_base/entries', 'grafana_base/clean_html'

    options[:trailing_slash] = true
    options[:skip_patterns] = [
      /\?/,
      %r{\A/},
      %r{//},
      %r{\A/?release-notes/},
      %r{\A/?community/}
    ]

    # Note: The upstream repositories are licensed under AGPL-3.0 (Grafana, Loki, Tempo, Mimir)
    # and Apache-2.0 (Alloy). grafana.com/docs does not publish a separate CC license in its footer;
    # confirm documentation redistribution terms with maintainers before merging.
    options[:attribution] = <<-HTML
      &copy; Grafana Labs<br>
      Source code licensed under the AGPL-3.0 License.
    HTML

    private

    def process_response?(response)
      super &&
        response.effective_path == response.path &&
        !response.path.include?('//') &&
        (response.body.include?('id=doc-article-text') || response.body.include?('id="doc-article-text"'))
    end

    def request_options
      super.merge(timeout: 60, connecttimeout: 15)
    end
  end
end
