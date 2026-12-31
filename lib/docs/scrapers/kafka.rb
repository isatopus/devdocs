module Docs
  class Kafka < UrlScraper
    self.name = 'Apache Kafka'
    self.slug = 'kafka'
    self.type = 'kafka'
    self.release = '4.4.0'
    self.base_url = 'https://kafka.apache.org/44/'
    self.links = {
      home: 'https://kafka.apache.org/',
      code: 'https://github.com/apache/kafka'
    }

    html_filters.push 'kafka/entries', 'kafka/clean_html'

    options[:container] = '.td-content'
    options[:trailing_slash] = true
    options[:root_title] = 'Apache Kafka'
    options[:rate_limit] = 60

    options[:skip_patterns] = [
      /_print\/?\z/,
      /\Ajavadoc/,
      /\Adocumentation/,
      /\Aindex\.xml\z/,
      /\Atags\//,
      /\A%7B%7Bversion%7D%7D/
    ]

    # https://github.com/apache/kafka/blob/trunk/LICENSE
    options[:attribution] = <<-HTML
      &copy; 2026 The Apache Software Foundation<br>
      Licensed under the Apache License, Version 2.0.<br>
      Apache Kafka, Kafka, and the Kafka logo are either registered trademarks or trademarks of The Apache Software Foundation.
    HTML

    def get_latest_version(opts)
      doc = fetch_doc('https://repo1.maven.org/maven2/org/apache/kafka/kafka-clients/maven-metadata.xml', opts)
      doc.at_css('release').text
    end
  end
end
