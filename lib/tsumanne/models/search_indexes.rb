# frozen_string_literal: true

# Response of `GET /<board_id>/indexes.php`, a keyword search over the indexes.
#
# `count` is `null` when listing every index instead of searching for one.
class SearchIndexesResponse < Data.define(:success, :messages, :count, :lastpage, :tags)
  # A single index (category) tag matched by the search. Only some boards report its `count`,
  # the number of threads filed under it.
  Tag = Data.define(:tag, :count) do
    def self.from_hash(hash)
      new(tag: hash.fetch("tag"), count: hash["count"])
    end

    # The fields in the order they are declared, leaving out the absent ones.
    def serialize = to_h.transform_keys(&:to_s).compact
  end

  def self.from_hash(hash)
    new(success: hash.fetch("success"), messages: hash["messages"], count: hash["count"],
        lastpage: hash.fetch("lastpage"), tags: hash.fetch("tags").map { |tag| Tag.from_hash(tag) })
  end

  def serialize = to_h.transform_keys(&:to_s).merge("tags" => tags.map(&:serialize)).compact
end
