module Docs
  class Prometheus < UrlScraper
    self.name = 'Prometheus'
    self.type = 'prometheus'
    self.release = '3.17.0'
    self.base_url = 'https://prometheus.io/docs/'
    self.root_path = 'introduction/overview/'
    self.links = {
      home: 'https://prometheus.io/',
      code: 'https://github.com/prometheus/prometheus'
    }

    html_filters.push 'prometheus/clean_html', 'prometheus/entries'

    options[:trailing_slash] = true
    options[:skip_patterns] = [
      %r{\Aprometheus/\d+\.\d+/},
      %r{\Aalerting/\d+\.\d+/},
      %r{\A(?:alerting|concepts|guides|instrumenting|introduction|operating|practices|prometheus|specs|tutorials|visualization)/\z},
      %r{\Aprometheus/latest/(?:command-line|configuration|querying)/\z},
      %r{\Aspecs/(?:om|prw)/\z}
    ]

    options[:replace_paths] = {
      'alerting/alertmanager/' => 'alerting/latest/alertmanager/',
      'alerting/configuration/' => 'alerting/latest/configuration/',
      'operating/configuration/' => 'prometheus/latest/configuration/configuration/',
      'concepts/remote_write_spec/' => 'specs/prw/remote_write_spec/',
      'specs/remote_write_spec/' => 'specs/prw/remote_write_spec/',
      'specs/remote_write_spec_2_0/' => 'specs/prw/remote_write_spec_2_0/',
      'querying/basics/' => 'prometheus/latest/querying/basics/',
      'visualization/template_reference/' => 'prometheus/latest/configuration/template_reference/'
    }

    options[:fix_urls] = ->(url) do
      url.sub!(%r{\A(https://prometheus\.io/docs/[^#?.]*[^/#?])(?=\z|#)}, '\1/')
      url
    end

    # https://github.com/prometheus/docs/blob/main/LICENSE
    # https://github.com/prometheus/prometheus/blob/main/LICENSE
    options[:attribution] = <<-HTML
      &copy; The Prometheus Authors<br>
      Licensed under the Apache License, Version 2.0.
    HTML

    def get_latest_version(opts)
      get_latest_github_release('prometheus', 'prometheus', opts).delete_prefix('v')
    end
  end
end
