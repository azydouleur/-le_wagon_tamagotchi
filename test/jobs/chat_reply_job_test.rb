require "test_helper"
require_relative "../support/chat_test_helpers"

class ChatReplyJobTest < ActiveJob::TestCase
  include ChatTestHelpers

  setup do
    @user = create_player("job@example.com")
    @challenge = build_challenge(@user)
    answer_all_questions(@challenge, @user)
    @chat = Chat.find_or_create_for!(@challenge)
    @chat.messages.create!(role: Message::USER_ROLE, content: "What is map?")
    @placeholder = @chat.messages.create!(role: Message::ASSISTANT_ROLE, content: "")
    @llm = use_fake_llm
  end

  teardown { restore_llm }

  test "saves the full answer in the placeholder" do
    ChatReplyJob.perform_now(@placeholder)

    assert_equal "Good question! What do you think `map` returns?", @placeholder.reload.content
    assert_not @chat.awaiting_reply?
  end

  test "streams the text then replaces the bubble with its final rendering" do
    broadcasts = capture_turbo_stream_broadcasts([ @challenge, :chat ]) do
      ChatReplyJob.perform_now(@placeholder)
    end

    assert_operator broadcasts.size, :>=, 2
    assert_equal "update", broadcasts.first["action"]
    assert_equal "content_message_#{@placeholder.id}", broadcasts.first["target"]
    assert_equal "replace", broadcasts.last["action"]
    assert_equal "message_#{@placeholder.id}", broadcasts.last["target"]
  end

  test "escapes HTML written by the AI while streaming" do
    use_fake_llm(FakeLlmClient.new(reply: "<script>alert('x')</script> done"))

    broadcasts = capture_turbo_stream_broadcasts([ @challenge, :chat ]) do
      ChatReplyJob.perform_now(@placeholder)
    end

    assert broadcasts.any?
    broadcasts.each { |stream| assert_not_includes stream.to_html, "<script>" }
  end

  test "shows an error reply and unblocks the chat when the AI fails" do
    use_fake_llm(FakeLlmClient.new(error: RubyLLM::ServerError.new("boom")))

    ChatReplyJob.perform_now(@placeholder)

    assert_equal AiCompanion::ERROR_REPLY, @placeholder.reload.content
    assert_not @chat.awaiting_reply?
  end

  test "never calls the AI again for an answered message" do
    @placeholder.update!(content: "Already answered")

    ChatReplyJob.perform_now(@placeholder)

    assert_nil @llm.question
    assert_equal "Already answered", @placeholder.reload.content
  end
end
