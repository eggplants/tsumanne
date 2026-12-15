# frozen_string_literal: true

# Response of `GET /<board_id>/<index>/<page>`, a page of archived threads.
class GetThreadsResponse < Data.define(:success, :messages, :lastpage, :count, :cid, :logs)
  # A single archived thread listed on the page.
  #
  # `url` holds a URI, and `date` and `last` hold times, all as strings. Only some boards report `access`,
  # and a thread posted without an image has no `thumb`. `public` and `del` are no longer part of the
  # response; they are kept for older archives.
  Log = Data.define(:id, :url, :date, :close, :res, :files, :access, :text, :thumb, :public, :del, :atid,
                    :last, :path, :category) do
    def self.from_hash(hash)
      new(id: hash.fetch("id"), url: hash.fetch("url"), date: hash.fetch("date"), close: hash.fetch("close"),
          res: hash.fetch("res"), files: hash.fetch("files"), access: hash["access"], text: hash.fetch("text"),
          thumb: hash["thumb"], public: hash["public"], del: hash["del"], atid: hash.fetch("atid"),
          last: hash.fetch("last"), path: hash.fetch("path"), category: hash.fetch("category"))
    end

    # The fields in the order they are declared, leaving out the absent ones.
    def serialize = to_h.transform_keys(&:to_s).compact
  end

  def self.from_hash(hash)
    new(success: hash.fetch("success"), messages: hash.fetch("messages"), lastpage: hash.fetch("lastpage"),
        count: hash.fetch("count"), cid: hash.fetch("cid"), logs: hash.fetch("logs").map { |log| Log.from_hash(log) })
  end

  def serialize = to_h.transform_keys(&:to_s).merge("logs" => logs.map(&:serialize)).compact
end
