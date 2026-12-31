module Docs
  class Alloy < GrafanaBase
    self.name = 'Alloy'
    self.slug = 'alloy'
    self.release = '1.23.0'
    self.base_url = 'https://grafana.com/docs/alloy/latest/'
    self.links = {
      home: 'https://grafana.com/oss/alloy/',
      code: 'https://github.com/grafana/alloy'
    }

    # Keep core docs and all component/stdlib/CLI/HTTP references; skip tutorials,
    # migration guides, and release information pages.
    options[:skip_patterns] = options[:skip_patterns] + [
      %r{\A/?tutorials/},
      %r{\A/?reference/release-information/},
      %r{\A/?set-up/migrate/}
    ]

    options[:attribution] = <<-HTML
      &copy; Grafana Labs<br>
      Source code licensed under the Apache License, Version 2.0.
    HTML

    def get_latest_version(opts)
      get_latest_github_release('grafana', 'alloy', opts)
    end
  end
end
