# frozen_string_literal: true

require_relative "tsumanne/api"
require_relative "tsumanne/version"

# API module for tsumanne.net includes knowledge as const.
module Tsumanne
  # API endpoint of tsumanne.net.
  BASE_URL = "https://tsumanne.net/"

  # Valid Board Identifiers.
  BOARD_IDS = { img: "si", may: "my", jun: "tj", dat: "sa", special: "sp" }.freeze
  # Corresponing orders to list indexes. (`index` is same as `category`)
  INDEXES_ORDERS = { hira: "↓あ", newer: "↓新" }.freeze

  class Error < StandardError; end
end
