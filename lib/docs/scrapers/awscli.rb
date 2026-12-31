module Docs
  class Awscli < UrlScraper
    # AWS CLI v2 spans ~468 services and 10,000+ subcommand pages.
    # To keep generation fast and db.json compact, this scraper indexes:
    # - the root command reference (index.html, including global options)
    # - every top-level service overview page (<service>/index.html)
    # - full subcommand pages for core everyday services below
    # Links to unscraped service subcommands remain external links to docs.aws.amazon.com.
    CORE_SUBCOMMAND_SERVICES = %w(s3 configure sso sts ecr).freeze

    self.name = 'AWS CLI'
    self.slug = 'awscli'
    self.type = 'simple'
    self.release = '2.44.11'
    self.base_url = 'https://docs.aws.amazon.com/cli/latest/reference/'
    self.root_path = 'index.html'
    self.links = {
      home: 'https://aws.amazon.com/cli/',
      code: 'https://github.com/aws/aws-cli'
    }

    html_filters.insert_before 'internal_urls', 'awscli/clean_html'
    html_filters.push 'awscli/entries'

    options[:container] = 'div.body[role="main"]'

    options[:only_patterns] = [
      %r{\A[^/]+/index\.html\z},
      %r{\A(?:#{CORE_SUBCOMMAND_SERVICES.join('|')})/[^/]+\.html\z}
    ]

    options[:attribution] = <<-HTML
      &copy; 2026 Amazon Web Services, Inc. or its affiliates. All rights reserved.<br>
      Licensed under the Apache License, Version 2.0.
    HTML

    def get_latest_version(opts)
      tags = get_github_tags('aws', 'aws-cli', opts)
      tag = tags.find { |t| t['name'].match?(/\A2\.\d+\.\d+\z/) }
      tag['name']
    end
  end
end
