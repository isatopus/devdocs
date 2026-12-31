module Docs
  # Official Apache Kafka JVM client SDK (org.apache.kafka:kafka-clients).
  # Apache Kafka does not publish a separate official Kotlin SDK; Java Javadocs
  # are used directly by both Java and Kotlin applications.
  #
  # Scoped to the client and shared common packages (org.apache.kafka.clients.*
  # and org.apache.kafka.common.*). Excludes broker/server, Connect, Streams,
  # coordinator, and CLI tools APIs to keep the documentation focused on the
  # client SDK.
  class KafkaClients < UrlScraper
    self.name = 'Kafka Clients'
    self.slug = 'kafka_clients'
    self.type = 'openjdk'
    self.release = '4.4.0'
    self.base_url = 'https://kafka.apache.org/44/javadoc/'
    self.root_path = 'index.html'
    self.links = {
      home: 'https://kafka.apache.org/',
      code: 'https://github.com/apache/kafka'
    }

    html_filters.push 'kafka_clients/entries', 'kafka_clients/clean_html'

    options[:container] = 'main'

    options[:only_patterns] = [
      %r{\Aorg/apache/kafka/clients/},
      %r{\Aorg/apache/kafka/common/}
    ]

    options[:skip_patterns] = [
      /package-tree\.html/,
      /package-use\.html/,
      /class-use\//,
      /doc-files\//,
      /\.svg/,
      /\.png/
    ]

    options[:attribution] = <<-HTML
      &copy; The Apache Software Foundation<br>
      Licensed under the Apache License, Version 2.0.<br>
      Apache Kafka, Kafka, and the Apache feather logo are either registered trademarks or trademarks of The Apache Software Foundation.
    HTML

    def get_latest_version(opts)
      doc = fetch_doc('https://repo1.maven.org/maven2/org/apache/kafka/kafka-clients/maven-metadata.xml', opts)
      doc.at_css('release')&.text&.strip || doc.css('version').last&.text&.strip
    end

    private

    # Strip HTML5 <wbr> tags before Nokogiri's HTML4 parser runs, otherwise
    # libxml2 treats <wbr> as a non-void element and swallows following siblings
    # inside generic signatures (e.g. KafkaProducer<K, V>).
    def parse(response)
      response.body.gsub!(%r{<wbr\s*/?>}i, '')
      super
    end
  end
end
