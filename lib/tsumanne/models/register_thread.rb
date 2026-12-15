# frozen_string_literal: true

# Response of `POST /<board_id>/input.php`, the thread registration endpoint.
#
# `tags` is only returned when the request actually attached categories.
class RegisterThreadResponse < Data.define(:success, :messages, :tags)
  # Result of attaching the requested categories to the registered thread.
  Tags = Data.define(:success, :messages) do
    def self.from_hash(hash)
      new(success: hash.fetch("success"), messages: hash.fetch("messages"))
    end

    def serialize = to_h.transform_keys(&:to_s).compact
  end

  def self.from_hash(hash)
    tags = hash["tags"]
    new(success: hash.fetch("success"), messages: hash.fetch("messages"), tags: (Tags.from_hash(tags) if tags))
  end

  # The fields in the order they are declared, leaving out the absent ones.
  def serialize = to_h.transform_keys(&:to_s).merge("tags" => tags&.serialize).compact
end
