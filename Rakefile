# frozen_string_literal: true

require "English"

require "bundler/gem_tasks"
require "rspec/core/rake_task"
require "rubocop/rake_task"

RSpec::Core::RakeTask.new(:spec)

RuboCop::RakeTask.new

namespace :mdl do
  desc "Format markdown files with markdownlint"
  task :format do
    system("bundle exec mdl -c .mdlrc #{Dir.glob("**/*.md") * "\s"}")
    puts "#{$CHILD_STATUS.success? ? :no : :some} errors found"
  end
end

task :default do
  %i[mdl:format rubocop:autocorrect_all spec].each do |task_name|
    padding = "=" * task_name.size
    puts <<~BANNER
      .｡*ﾟ+.*.｡　　#{padding}　　ﾟ+..｡*ﾟ+
      .｡*ﾟ+.*.｡　　#{task_name}　　ﾟ+..｡*ﾟ+
      .｡*ﾟ+.*.｡　　#{padding}　　ﾟ+..｡*ﾟ+
    BANNER
    Rake::Task[task_name].execute
  end
end
