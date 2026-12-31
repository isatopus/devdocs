module Docs
  class GitlabCi < Gitlab
    self.name = 'GitLab CI/CD'
    self.slug = 'gitlab_ci'
    self.release = '19.7'
    self.base_url = 'https://docs.gitlab.com/ci/'
    self.links = {
      home: 'https://docs.gitlab.com/ci/',
      code: 'https://gitlab.com/gitlab-org/gitlab'
    }

    options[:skip_patterns] = [
      /\/img\//,
      /\.(?:png|jpe?g|gif|svg|webp|pdf)\z/i,
      /\Apipelines\/(?:compute_minutes|dedicated_hosted_runner_compute_minutes|instance_runner_compute_minutes)\//,
      /\Asecrets\/secrets_manager\/(?:credit_usage|secrets_manager_billing)\//,
      /\Asustainability\//
    ]

    def get_latest_version(opts)
      versions = fetch_json('https://docs.gitlab.com/versions.json', opts)
      versions.first['current']
    end
  end
end
