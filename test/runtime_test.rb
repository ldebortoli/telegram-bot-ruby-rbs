# frozen_string_literal: true

require_relative "test_helper"
require "minitest/mock"

describe "telegram-bot-ruby runtime assumptions" do
  it "constructs a documented type with generated readers" do
    user = Telegram::Bot::Types::User.new(id: 1, is_bot: false, first_name: "Ada")

    _(user.id).must_equal(1)
    _(user.username).must_be_nil
  end

  it "recognizes snake_case and camelCase endpoint names without a request" do
    api = Telegram::Bot::Api.new("test-token")

    _(api.respond_to?(:send_message)).must_equal(true)
    _(api.respond_to?(:sendMessage)).must_equal(true)
  end

  it "deserializes both spellings of getMe into the version-specific type without a network call" do
    api = Telegram::Bot::Api.new("test-token")
    data = {
      id: 1, is_bot: true, first_name: "Ada", active_usernames: ["AdaBot"],
      can_join_groups: true, can_read_all_group_messages: false,
      supports_guest_queries: false, supports_inline_queries: false,
      needs_inline_query_location: false, can_connect_to_business: false,
      has_main_web_app: false, has_topics_enabled: false,
      allows_users_to_create_topics: false, has_topic_sidebar: false,
      can_manage_bots: false, supports_join_request_queries: false
    }
    klass = if CLIENT_VERSION >= Gem::Version.new("2.10.0")
              Telegram::Bot::Types::BotFullInfo
            else
              Telegram::Bot::Types::User
            end
    supported_fields = klass.schema.keys.map(&:name)
    response = { "ok" => true, "result" => data.slice(*supported_fields).transform_keys(&:to_s) }
    api.stub(:call, ->(endpoint) { _(endpoint).must_equal("getMe"); response }) do
      [api.get_me, api.getMe].each do |bot|
        _(bot).must_be_instance_of(klass)
        _(bot.first_name).must_equal("Ada")
        _(bot.username).must_be_nil
        _(bot.active_usernames).must_equal(["AdaBot"]) if supported_fields.include?(:active_usernames)
      end
    end
  end

  it "models the deployed client's support for recursive rich text" do
    rich_text = Telegram::Bot::Types::RichText
    if CLIENT_VERSION == Gem::Version.new("2.8.0")
      _(rich_text.try("hello").failure?).must_equal(true)
      _(rich_text.try(["hello"]).failure?).must_equal(true)
      return
    end

    _(rich_text.try("hello").success?).must_equal(true)
    text = Telegram::Bot::Types::RichTextBold.new(text: ["hello", { type: "italic", text: "world" }])
    block = Telegram::Bot::Types::InputRichBlockBlockQuotation.new(
      blocks: [{ type: "paragraph", text: text.to_h }]
    )

    _(block.blocks.first).must_be_kind_of(Telegram::Bot::Types::InputRichBlockParagraph)
    _(block.blocks.first.text).must_be_kind_of(Telegram::Bot::Types::RichTextBold)
    _(block.blocks.first.text.text.last).must_be_kind_of(Telegram::Bot::Types::RichTextItalic)
  end
end
