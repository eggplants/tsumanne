# frozen_string_literal: true

require "net/http"
# MRI's net/http loads openssl by itself for an https URI; Spinel's needs it required up front.
require "openssl"
require "uri"
require "json"

require_relative "models/get_threads"
require_relative "models/search_thread_from_uri"
require_relative "models/search_indexes"
require_relative "models/register_thread"

# API module for tsumanne.net includes knowledge as const.
module Tsumanne
  # Client for the tsumanne.net endpoints of a single board.
  class API
    # The board's identifier in the site's paths (`si` for `:img`).
    attr_reader :board_id

    # `board_id` is one of the keys of BOARD_IDS. Any other value raises TypeError, as it did when
    # sorbet-runtime checked it.
    def initialize(board_id:)
      @board_id = BOARD_IDS.fetch(board_id) { raise TypeError, "unknown board: #{board_id.inspect}" }
    end

    def get_threads(index: "all", page: 1)
      # https://tsumanne.net/si/all/1
      # https://tsumanne.net/si/hoge/1
      GetThreadsResponse.from_hash(fetch_json(paths: [index, page.to_s]))
    end

    # Returns the HTML document of an archived thread, as served by the site (Shift_JIS encoded).
    #
    # `mht.php` used to answer with a merged export of the thread. The site now builds that export in
    # the browser, from the list of the thread's files that `zip.php` answers with. This returns the
    # first of them: the document itself, which refers to its images instead of embedding them.
    def get_thread_mht(thread_id)
      # https://tsumanne.net/si/zip.php?id=129691 -> ["data/2010/05/05/129691/index.html", ...]
      uri = join_paths(BASE_URL, [@board_id, "zip.php"])
      uri.query = URI.encode_www_form({ id: thread_id })
      res = Net::HTTP.get_response(uri)
      raise Error, "thread #{thread_id} is not archived (HTTP #{res.code})" unless res.is_a?(Net::HTTPSuccess)

      Net::HTTP.get(URI.join(uri, JSON.parse(res.body).first))
    end

    # Returns nil when `thread_path` is not of the form `YYYY/MM/DD/<thread id>`.
    def get_thread_from_path(thread_path)
      # https://tsumanne.net/si/data/2023/08/30/8883354/
      match_data = %r{^\d{4}/\d{2}/\d{2}/(?<thread_id>\d+)$}.match(thread_path)
      return if match_data.nil?

      get_thread_mht(match_data[:thread_id])
    end

    def search_thread_from_uri(uri)
      # https://tsumanne.net/si/indexes.php?format=json&w=...&sbmt=URL
      # https://tsumanne.net/si/indexes.php?format=json&w=https%3A%2F%2Fimg.2chan.net%2Fb%2Fres%2F86279902.htm&sbmt=URL
      SearchThreadFromUriResponse.from_hash(
        fetch_json(paths: ["indexes.php"], query: { w: uri, sbmt: :URL })
      )
    end

    def search_indexes(keyword: nil, order: :newer, page: 1)
      # https://tsumanne.net/si/indexes.php?format=json&w=&sbmt=%E2%86%93%E6%96%B0
      SearchIndexesResponse.from_hash(
        fetch_json(paths: ["indexes.php"], query: { w: keyword, sbmt: INDEXES_ORDERS[order], p: page })
      )
    end

    def register_thread(uri, indexes: nil)
      # post, https://tsumanne.net/si/input.php?format=json&url=...&category=...
      RegisterThreadResponse.from_hash(
        fetch_json(paths: ["input.php?format=json"], query: { url: uri, category: (indexes || []).join(",") },
                   method: :post)
      )
    end

    private

    def fetch(paths: nil, query: nil, method: :get)
      uri = join_paths(BASE_URL, [@board_id] + (paths || []))
      query = URI.encode_www_form(query || {})

      case method
      when :get
        uri.query = query
        Net::HTTP.get(uri)
      when :post
        # Without an explicit form content type the server does not populate `$_POST`,
        # and answers with a PHP warning followed by a "not permitted URL" error.
        Net::HTTP.post(uri, query, "Content-Type" => "application/x-www-form-urlencoded").body
      end
    end

    def fetch_json(paths: nil, query: nil, method: :get)
      query ||= {}
      JSON.parse(fetch(paths:, query: query.merge({ format: :json }), method:))
    end

    # `File.join` takes every part at once. Folding the parts with `reduce` instead made Spinel
    # refuse the build (https://github.com/matz/spinel/issues/15600).
    def join_paths(base, paths)
      URI.parse(File.join([base] + paths))
    end
  end
end
