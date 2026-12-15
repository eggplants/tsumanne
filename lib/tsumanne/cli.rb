# frozen_string_literal: true

require "json"
require "optparse"
require "uri"

require_relative "../tsumanne"

module Tsumanne
  # Command line entry point for the `tsumanne` executable.
  class CLI
    # Named here rather than taken from `$0`, so that the gem, the native binary and the specs print the same help.
    PROGRAM_NAME = "tsumanne"

    # Subcommands, in the order `--help` lists them.
    COMMANDS = {
      "threads" => "List the archived threads of a board",
      "thread" => "Print an archived thread, by id or by archive path",
      "search" => "Find the archived thread of a 2chan.net thread URI",
      "indexes" => "List the indexes, or search them by keyword",
      "register" => "Ask the site to archive a 2chan.net thread"
    }.freeze

    # Raised by `--help`, to print the help of the parser at hand.
    class HelpNeeded < StandardError; end

    # Raised by `--version`.
    class VersionNeeded < StandardError; end

    # Runs `args` as a command line and returns the exit status the executable should exit with.
    def self.start(args)
      new(args).run
    end

    def initialize(args)
      @args = args.dup
      @board = "img"
      # Reassigned to the subcommand parser, so that `--help` educates about the command at hand.
      @parser = global_parser
    end

    def run
      execute
      0
    rescue HelpNeeded
      $stdout.puts(@parser.help)
      0
    rescue VersionNeeded
      $stdout.puts("#{PROGRAM_NAME} #{VERSION}")
      0
    rescue OptionParser::ParseError, URI::InvalidURIError, Error => e
      warn("Error: #{e.message}")
      1
    end

    private

    def execute
      # `order!` stops at the command, and leaves it and everything after it in `@args`.
      @parser.order!(@args)
      command = @args.shift
      raise HelpNeeded if command.nil?
      raise Error, "unknown command `#{command}`" unless COMMANDS.key?(command)

      run_command(command, API.new(board_id: @board.to_sym))
    end

    def run_command(command, api)
      case command
      when "threads" then threads(api)
      when "thread" then thread(api)
      when "search" then search(api)
      when "indexes" then indexes(api)
      else register(api)
      end
    end

    def threads(api)
      index = "all"
      page = 1
      parse_command("threads [options]") do |parser|
        parser.on("-i", "--index=INDEX", "Index (category) to list (default: all)") { |value| index = value }
        parser.on("-p", "--page=PAGE", Integer, "Page to list (default: 1)") { |value| page = value }
      end
      print_json(api.get_threads(index:, page:))
    end

    def thread(api)
      parse_command("thread [options] <thread id | archive path>")
      target = operand("`thread` needs a thread id or an archive path")
      $stdout.puts(/\A\d+\z/.match?(target) ? api.get_thread_mht(target) : thread_from_path(api, target))
    end

    def thread_from_path(api, target)
      api.get_thread_from_path(target) ||
        raise(Error, "`#{target}` is not an archive path (expected `YYYY/MM/DD/<thread id>`)")
    end

    def search(api)
      parse_command("search [options] <thread uri>")
      print_json(api.search_thread_from_uri(URI.parse(operand("`search` needs a 2chan.net thread URI"))))
    end

    def indexes(api)
      keyword = nil
      order = "newer"
      page = 1
      parse_command("indexes [options]") do |parser|
        parser.on("-k", "--keyword=KEYWORD", "Keyword to search the indexes for") { |value| keyword = value }
        parser.on("-o", "--order=ORDER", INDEXES_ORDERS.keys.map(&:to_s),
                  "Order to list the indexes in: newer (default), hira") { |value| order = value }
        parser.on("-p", "--page=PAGE", Integer, "Page to list (default: 1)") { |value| page = value }
      end
      print_json(api.search_indexes(keyword:, order: order.to_sym, page:))
    end

    def register(api)
      indexes = []
      parse_command("register [options] <thread uri>") do |parser|
        parser.on("-i", "--index=INDEX", "Index (category) to file the thread under, repeatable") do |value|
          indexes << value
        end
      end
      uri = URI.parse(operand("`register` needs a 2chan.net thread URI"))
      print_json(api.register_thread(uri, indexes:))
    end

    def global_parser
      parser = new_parser("[global options] <command> [options] [arguments]")
      parser.on("-b", "--board=BOARD", BOARD_IDS.keys.map(&:to_s),
                "Board to talk to: #{BOARD_IDS.keys.join(", ")} (default: img)") { |value| @board = value }
      parser.on("-v", "--version", "Print version and exit") { raise VersionNeeded }
      parser.on("-h", "--help", "Show this message") { raise HelpNeeded }
      parser.separator("")
      parser.separator("Commands:")
      COMMANDS.each do |name, description|
        parser.separator(format("  %-8<name>s  %<description>s", name:, description:))
      end
      parser
    end

    # Parses the options of the command at hand, wherever they are, leaving its operands in `@args`.
    def parse_command(usage)
      parser = new_parser("[global options] #{usage}")
      yield parser if block_given?
      parser.on("-h", "--help", "Show this message") { raise HelpNeeded }
      @parser = parser
      parser.permute!(@args)
    end

    def new_parser(usage)
      parser = OptionParser.new("Usage: #{PROGRAM_NAME} #{usage}", 24, "  ")
      parser.separator("")
      parser.separator("Options:")
      parser
    end

    def operand(message)
      @args.shift || raise(Error, message)
    end

    def print_json(response)
      $stdout.puts(JSON.generate(response.serialize))
    end
  end
end
