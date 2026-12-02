# frozen_string_literal: true

require_relative "test_helper"
require "yaml"

describe "generated signature coverage" do
  before do
    @wrapper_root = Gem.loaded_specs.fetch("telegram-bot-ruby").full_gem_path
    @type_root = File.join(@wrapper_root, "lib/telegram/bot/types")
    @signature_root = File.join(ROOT, "sig/telegram/bot/types")
  end

  it "declares every concrete Dry::Struct type and reader" do
    missing = []

    Dir[File.join(@type_root, "*.rb")].sort.each do |source_path|
      source = File.read(source_path)
      class_name = source[/^\s*class ([A-Z][A-Za-z0-9]+) < Base/, 1]
      next unless class_name

      signature_path = File.join(@signature_root, "#{class_name.gsub(/([a-z\d])([A-Z])/, '\\1_\\2').downcase}.rbs")
      unless File.file?(signature_path)
        missing << class_name
        next
      end

      signature = File.read(signature_path)
      fields = source.scan(/^\s*attribute\?? :([a-zA-Z0-9_]+),/).flatten
      fields.each { |field| missing << "#{class_name}##{field}" unless signature.include?("attr_reader #{field}:") }
    end

    _(missing).must_be_empty
  end

  it "declares every dynamic API endpoint in both supported spellings" do
    endpoint_source = File.read(File.join(@wrapper_root, "lib/telegram/bot/api/endpoints.rb"))
    endpoints = endpoint_source.scan(/^\s*'([^']+)' =>/).flatten
    api_signature = File.read(File.join(ROOT, "sig/telegram/bot/api.rbs"))
    missing = endpoints.flat_map do |endpoint|
      snake = endpoint.gsub(/([A-Z]+)([A-Z][a-z])/, '\\1_\\2').gsub(/([a-z\d])([A-Z])/, '\\1_\\2').downcase
      [snake, endpoint].uniq.reject { |name| api_signature.include?("def #{name}:") }
    end

    _(missing).must_be_empty
  end

  it "models the getMe result type and settings available in the installed client" do
    api_signature = File.read(File.join(ROOT, "sig/telegram/bot/api.rbs"))
    result_type = CLIENT_VERSION >= Gem::Version.new("2.10.0") ? "BotFullInfo" : "User"
    _(api_signature).must_include("def get_me: () -> Types::#{result_type}")
    _(api_signature).must_include("def getMe: () -> Types::#{result_type}")
    unless result_type == "BotFullInfo"
      _(api_signature).wont_include("def set_my_settings:")
      return
    end
    _(api_signature).must_match(/def set_my_settings: .*\?callback_query_mode: String\) -> bool$/)
    _(File.read(File.join(@signature_root, "bot_full_info.rbs"))).must_include(
      "attr_reader active_usernames: Array[String]?"
    )
  end

  it "records the official source and unsupported API surface" do
    compatibility = YAML.safe_load_file(File.join(ROOT, "data/compatibility.yml"))
    api_versions = { "2.8" => "10.2", "2.9" => "10.4", "2.10" => "10.5" }
    client_minor = CLIENT_VERSION.segments.first(2).join(".")
    _(compatibility.fetch("telegram_bot_api")).must_equal(api_versions.fetch(client_minor))
    _(compatibility.fetch("telegram_bot_ruby")).must_equal(CLIENT_VERSION.to_s)
    _(compatibility.dig("not_yet_in_wrapper", "methods")).must_be_kind_of(Array)
  end
end
