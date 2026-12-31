module Docs
  class Mongodb
    class EntriesFilter < Docs::EntriesFilter
      SUFFIX_RE = %r{\s*\((?:
        query\s+predicate\s+operator |
        query\s+operator |
        aggregation\s+stage |
        aggregation\s+expression\s+operator |
        aggregation\s+expression |
        aggregation\s+operator |
        aggregation |
        accumulator\s+operator |
        expression\s+operator |
        window\s+operator |
        window\s+function |
        update\s+operator |
        projection\s+operator |
        array\s+update\s+operator |
        bitwise\s+update\s+operator |
        field\s+update\s+operator |
        mongosh\s+method |
        database\s+command |
        administrative\s+command |
        command
      )\)\s*\z}ix

      def get_name
        heading = at_css('h1')
        return slug unless heading

        raw = heading.dup
        raw.css('a.headerlink, span[role="status"], svg, button').remove
        text = raw.content.strip.gsub(/\s+/, ' ')
        while text.sub!(SUFFIX_RE, ''); end
        text.empty? ? slug : text
      end

      def get_type
        normalized_slug = slug.sub(%r{(?:/index)?/?\z}, '')
        return 'Reference' if normalized_slug == 'reference' || normalized_slug == 'reference/limits'

        case normalized_slug
        when %r{\Areference/operator/query}, %r{\Areference/mql/query-predicates}
          'Query Operators'
        when %r{\Areference/operator/projection}, %r{\Areference/mql/projection}
          'Projection Operators'
        when %r{\Areference/operator/update}, %r{\Areference/mql/update}
          'Update Operators'
        when %r{\Areference/mql/aggregation-stages}
          'Aggregation Stages'
        when %r{\Areference/mql/accumulators}
          'Aggregation Accumulators'
        when %r{\Areference/mql/expressions}
          'Aggregation Expressions'
        when %r{\Areference/mql/window-functions}
          'Window Functions'
        when %r{\Areference/operator/aggregation}
          aggregation_operator_type
        when %r{\Areference/mql}
          'MQL Reference'
        when %r{\Areference/method/db\.collection\.}
          'Collection Methods'
        when %r{\Areference/method/cursor\.}
          'Cursor Methods'
        when %r{\Areference/method/bulk\.}, %r{\Areference/method/bulkwriteresult}
          'Bulk Write Methods'
        when %r{\Areference/method/rs\.}
          'Replica Set Methods'
        when %r{\Areference/method/(?:mongo\.|connect\z|session|passwordprompt)}
          'Connection & Session Methods'
        when %r{\Areference/method/db\.}
          'Database Methods'
        when %r{\Areference/method}
          'mongosh Methods'
        when %r{\Areference/command}
          'Database Commands'
        when %r{\Areference/bson}, %r{\Areference/mongodb-extended-json}
          'BSON & Data Types'
        when %r{\Areference/connection-string}
          'Connection Strings'
        when 'crud', 'aggregation', 'indexes', 'data-modeling', 'core/transactions'
          'Guides'
        else
          'Reference'
        end
      end

      def additional_entries
        normalized_slug = slug.sub(%r{(?:/index)?/?\z}, '')
        return [] unless %w(
          reference/bson-types
          reference/connection-string-options
          reference/limits
          crud
          aggregation
          indexes
          data-modeling
          core/transactions
        ).include?(normalized_slug)

        entries = []
        base_name = name
        seen = Set.new([base_name.downcase])

        css('h2').each do |node|
          id = node['id'] || node.at_css('div[id]')&.[]('id')
          next if id.nil? || id.empty?

          copy = node.dup
          copy.css('a.headerlink, span[role="status"], svg, button').remove
          text = copy.content.strip.gsub(/\s+/, ' ')
          next if text.empty? || text.length > 80
          next if text.match?(/\A(see also|learn more|related|next steps|on this page)\z/i)

          key = text.downcase
          next if seen.include?(key)
          seen << key

          entries << ["#{base_name}: #{text}", id]
        end

        entries
      end

      private

      def aggregation_operator_type
        heading_text = at_css('h1')&.content.to_s.downcase
        if heading_text.include?('aggregation stage')
          'Aggregation Stages'
        elsif heading_text.include?('accumulator')
          'Aggregation Accumulators'
        elsif heading_text.include?('window')
          'Window Functions'
        elsif heading_text.include?('expression')
          'Aggregation Expressions'
        else
          'Aggregation Operators'
        end
      end
    end
  end
end
