module Docs
  class Gitlab
    class EntriesFilter < Docs::EntriesFilter
      CI_TYPE_NAMES = {
        '' => 'Getting Started',
        'yaml' => 'YAML Reference',
        'ci_cd_for_external_repos' => 'External Repos',
        'gitlab_google_cloud_integration' => 'Google Cloud',
        'cloud_deployment' => 'Cloud Deployment',
        'cloud_services' => 'Cloud Services',
        'pipeline_editor' => 'Pipeline Editor',
        'pipeline_security' => 'Pipeline Security',
        'interactive_web_terminal' => 'Web Terminal',
        'resource_groups' => 'Resource Groups',
        'review_apps' => 'Review Apps',
        'secure_files' => 'Secure Files',
        'test_cases' => 'Test Cases',
        'quick_start' => 'Quick Start',
        'mobile_devops' => 'Mobile DevOps',
        'chatops' => 'ChatOps'
      }.freeze

      CLI_GUIDE_SECTIONS = %w[
        authentication configuration connection proxies commands whatsnew
      ].freeze

      CLI_STANDALONE_COMMANDS = %w[
        api changelog check-update completion iteration job orbit search snippet timelog user version
      ].freeze

      YAML_SKIP_HEADINGS = %w[
        keywords global-keywords header-keywords job-keywords deprecated-keywords
      ].freeze

      def get_name
        h1 = at_css('h1')
        return slug.sub(/\/\z/, '') unless h1
        name = h1.content.strip
        name.gsub!(/\s+/, ' ')
        name
      end

      def get_type
        if cli?
          get_cli_type
        else
          get_ci_type
        end
      end

      def additional_entries
        return [] if cli?
        return yaml_entries if slug == 'yaml/'
        []
      end

      private

      def cli?
        base_url.path == '/cli/'
      end

      def get_ci_type
        first = slug.split('/').first.to_s
        CI_TYPE_NAMES[first] || first.tr('_-', ' ').split.map(&:capitalize).join(' ')
      end

      def get_cli_type
        first = slug.split('/').first.to_s
        return 'Guides' if first.empty? || CLI_GUIDE_SECTIONS.include?(first)
        return 'Commands' if CLI_STANDALONE_COMMANDS.include?(first)
        "glab #{first}"
      end

      def yaml_entries
        entries = []
        seen = Set.new([name])

        css('h2[id], h3[id]').each do |node|
          id = node['id']
          next if id.blank? || YAML_SKIP_HEADINGS.include?(id)
          code = node.at_css('code')
          next unless code
          label = code.content.strip
          next if label.blank? || seen.include?(label)
          seen.add(label)
          entries << [label, id, 'YAML Keywords']
        end

        entries
      end
    end
  end
end
