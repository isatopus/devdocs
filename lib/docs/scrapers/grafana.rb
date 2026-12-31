module Docs
  class Grafana < GrafanaBase
    self.name = 'Grafana'
    self.slug = 'grafana'
    self.release = '13.4.1'
    self.base_url = 'https://grafana.com/docs/grafana/latest/'
    self.links = {
      home: 'https://grafana.com/grafana/',
      code: 'https://github.com/grafana/grafana'
    }

    # Scope to core OSS/reference docs; skip release churn, enterprise licensing,
    # cloud-only APIs, and AI/CLI assistant guides to keep the bundle lean and focused.
    options[:skip_patterns] = options[:skip_patterns] + [
      %r{\A/?whatsnew/},
      %r{\A/?upgrade-guide/},
      %r{\A/?administration/enterprise-licensing/},
      %r{\A/?ai-tools/},
      %r{\A/?developer-resources/api-reference/cloud-api/}
    ]

    def get_latest_version(opts)
      get_latest_github_release('grafana', 'grafana', opts)
    end
  end
end
