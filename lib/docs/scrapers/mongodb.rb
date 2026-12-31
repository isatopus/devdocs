module Docs
  class Mongodb < UrlScraper
    self.name = 'MongoDB'
    self.type = 'simple'
    self.release = '9.0.9'
    self.base_url = 'https://www.mongodb.com/docs/manual/'
    self.root_path = 'reference/'
    self.links = {
      home: 'https://www.mongodb.com/',
      code: 'https://github.com/mongodb/mongo'
    }

    CORE_COMMANDS = %w(
      aggregate
      count
      distinct
      mapreduce
      bulkwrite
      delete
      find
      findandmodify
      insert
      update
      plancacheclear
      plancacheclearfilters
      plancachelistfilters
      plancachesetfilter
      aborttransaction
      committransaction
      endsessions
      killallsessions
      killallsessionsbypattern
      killsessions
      refreshsessions
      startsession
      authenticate
      logout
      create
      createindexes
      drop
      dropindexes
      explain
      getmore
      listcollections
      listdatabases
      listindexes
      ping
      renamecollection
      collmod
      collstats
      dbstats
      validate
      buildinfo
      hello
      connectionstatus
      serverstatus
      currentop
      killop
    ).freeze

    self.initial_paths = [
      'reference/mql/',
      'reference/method/',
      'reference/command/',
      'reference/bson-types/',
      'reference/bson-type-comparison-order/',
      'reference/mongodb-extended-json/',
      'reference/connection-string/',
      'reference/connection-string-options/',
      'reference/limits/',
      'crud/',
      'aggregation/',
      'indexes/',
      'data-modeling/',
      'core/transactions/',
      *CORE_COMMANDS.map { |cmd| "reference/command/#{cmd}/" }
    ]

    html_filters.push 'mongodb/entries', 'mongodb/clean_html'

    options[:container] = 'main'
    options[:trailing_slash] = true
    options[:skip_links] = false

    options[:only_patterns] = [
      /\Areference\/?\z/,
      /\Areference\/mql\//,
      /\Areference\/operator\/(aggregation|query|update|projection)\//,
      /\Areference\/method\//,
      /\Areference\/command\/?\z/,
      Regexp.union(CORE_COMMANDS.map { |cmd| /\Areference\/command\/#{Regexp.escape(cmd)}\/?\z/ }),
      /\Areference\/bson-types\/?\z/,
      /\Areference\/bson-type-comparison-order\/?\z/,
      /\Areference\/mongodb-extended-json\/?\z/,
      /\Areference\/connection-string\/?\z/,
      /\Areference\/connection-string-options\/?\z/,
      /\Areference\/limits\/?\z/,
      /\Acrud\/?\z/,
      /\Aaggregation\/?\z/,
      /\Aindexes\/?\z/,
      /\Adata-modeling\/?\z/,
      /\Acore\/transactions\/?\z/
    ]

    options[:skip_patterns] = [
      # Atlas Stream Processing (Atlas-only)
      /\Areference\/method\/sp\./,
      # Sharding administration methods
      /\Areference\/method\/sh\./,
      /\Areference\/method\/convertshardkeytohashed/,
      # CSFLE / Queryable Encryption client key vault methods
      /\Areference\/method\/keyvault\./,
      /\Areference\/method\/clientencryption\./,
      /\Areference\/method\/get(keyvault|clientencryption)/,
      # Redirecting legacy operator index pages (mapped to reference/mql/*)
      /\Areference\/operator\/(query|aggregation|update|projection)\/?\z/,
      # Atlas Search / Vector Search operators & commands
      /\Areference\/operator\/aggregation\/(search|searchmeta|vectorsearch)\/?\z/,
      /\Areference\/command\/.*searchindex/i
    ]

    options[:fix_urls] = ->(url) do
      url.sub!(%r{/reference/operator/?(?=#|\z)}, '/reference/mql/')
      url.sub!(%r{/reference/operator/query/?(?=#|\z)}, '/reference/mql/query-predicates/')
      url.sub!(%r{/reference/operator/aggregation/?(?=#|\z)}, '/reference/mql/expressions/')
      url.sub!(%r{/reference/operator/update/?(?=#|\z)}, '/reference/mql/update/')
      url.sub!(%r{/reference/operator/projection/?(?=#|\z)}, '/reference/mql/projection/')
      url
    end

    options[:attribution] = <<-HTML
      &copy; MongoDB, Inc.<br>
      Documentation copyrighted by MongoDB, Inc. MongoDB Server is licensed under the Server Side Public License (SSPL) v1.0.
    HTML

    def get_latest_version(opts)
      tags = fetch_json('https://api.github.com/repos/mongodb/mongo/tags?per_page=30', opts)
      tags
        .map { |t| t['name'] }
        .grep(/\Ar\d+\.\d+\.\d+\z/)
        .map { |t| t.delete_prefix('r') }
        .max_by { |v| Gem::Version.new(v) }
    end
  end
end
