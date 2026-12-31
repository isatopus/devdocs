module Docs
  class Tempo < GrafanaBase
    self.name = 'Tempo'
    self.slug = 'tempo'
    self.release = '3.1.2'
    self.base_url = 'https://grafana.com/docs/tempo/latest/'
    self.links = {
      home: 'https://grafana.com/oss/tempo/',
      code: 'https://github.com/grafana/tempo'
    }

    # Scope out release notes, community pages, and standalone docker-example walkthrough.
    options[:skip_patterns] = options[:skip_patterns] + [
      %r{\A/?docker-example/}
    ]

    def get_latest_version(opts)
      get_latest_github_release('grafana', 'tempo', opts)
    end
  end
end
