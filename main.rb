# frozen_string_literal: true

# The entry point for Spinel: `spinel main.rb -o tsumanne` compiles this one file into a native
# binary, which is how `mise run build` and the release build it. exe/tsumanne is the same entry
# point for the gem, on MRI.

require_relative "lib/tsumanne/cli"

exit(Tsumanne::CLI.start(ARGV))
