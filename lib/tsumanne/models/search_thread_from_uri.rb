# frozen_string_literal: true

# Response of `GET /<board_id>/indexes.php?sbmt=URL`, a lookup of archived threads by their source URI.
class SearchThreadFromUriResponse < Data.define(:success, :logs, :messages)
  # An archived thread whose source URI matched the query. `url` holds a URI, as a string.
  Log = Data.define(:id, :url, :path, :category) do
    def self.from_hash(hash)
      new(id: hash.fetch("id"), url: hash.fetch("url"), path: hash.fetch("path"), category: hash.fetch("category"))
    end

    def serialize = to_h.transform_keys(&:to_s).compact
  end

  def self.from_hash(hash)
    new(success: hash.fetch("success"), logs: hash.fetch("logs").map { |log| Log.from_hash(log) },
        messages: hash["messages"])
  end

  # The fields in the order they are declared, leaving out the absent ones.
  def serialize = to_h.transform_keys(&:to_s).merge("logs" => logs.map(&:serialize)).compact
end
