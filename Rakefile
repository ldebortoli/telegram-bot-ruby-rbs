# frozen_string_literal: true

require "bundler/gem_tasks"
require "rake/testtask"

desc "Regenerate signatures from the installed wrapper and API snapshot"
task :generate do
  ruby File.join(__dir__, "script/generate")
end

desc "Refresh the normalized official Telegram Bot API snapshot"
task :update_api do
  abort "Use the project root to refresh the current API snapshot" unless Bundler.root.to_s == __dir__

  ruby File.join(__dir__, "script/update_api")
end

Rake::TestTask.new do |task|
  task.libs << File.join(__dir__, "test")
  task.pattern = File.join(__dir__, "test/**/*_test.rb")
end

desc "Validate every generated RBS declaration"
task :validate do
  sh "bundle exec rbs -r logger -I sig validate"
end

desc "Require complete line, branch and method coverage for the generator"
task :coverage do
  ENV["RBS_GENERATOR_COVERAGE"] = "1"
  Rake::Task[:test].invoke
end

task default: %i[coverage validate]
