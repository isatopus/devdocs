module Docs
  class Mimir < GrafanaBase
    self.name = 'Mimir'
    self.slug = 'mimir'
    self.release = '3.2.8'
    self.base_url = 'https://grafana.com/docs/mimir/latest/'
    self.links = {
      home: 'https://grafana.com/oss/mimir/',
      code: 'https://github.com/grafana/mimir'
    }

    def get_latest_version(opts)
      get_latest_github_release('grafana', 'mimir', opts).sub(/\Amimir-/, '')
    end
  end
end
