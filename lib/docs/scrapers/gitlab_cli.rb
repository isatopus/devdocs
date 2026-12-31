module Docs
  class GitlabCli < Gitlab
    self.name = 'GitLab CLI'
    self.slug = 'gitlab_cli'
    self.release = '1.141.0'
    self.base_url = 'https://docs.gitlab.com/cli/'
    self.links = {
      home: 'https://docs.gitlab.com/cli/',
      code: 'https://gitlab.com/gitlab-org/cli'
    }

    # Docs: CC BY-SA 4.0 (docs.gitlab.com footer)
    # Code: MIT License (https://gitlab.com/gitlab-org/cli/-/raw/main/LICENSE)
    options[:attribution] = <<-HTML
      &copy; GitLab Inc.<br>
      Documentation licensed under the Creative Commons Attribution-ShareAlike 4.0 International License (CC BY-SA 4.0).<br>
      GitLab CLI (glab) is licensed under the MIT License.
    HTML

    def get_latest_version(opts)
      release = fetch_json('https://gitlab.com/api/v4/projects/gitlab-org%2Fcli/releases/permalink/latest', opts)
      release['tag_name'].delete_prefix('v')
    end
  end
end
