module Docs
  class Loki < GrafanaBase
    self.name = 'Loki'
    self.slug = 'loki'
    self.release = '3.7.11'
    self.base_url = 'https://grafana.com/docs/loki/latest/'
    self.links = {
      home: 'https://grafana.com/oss/loki/',
      code: 'https://github.com/grafana/loki'
    }

    def get_latest_version(opts)
      get_latest_github_release('grafana', 'loki', opts)
    end
  end
end
