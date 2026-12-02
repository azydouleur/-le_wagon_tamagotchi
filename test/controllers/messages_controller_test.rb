require "test_helper"
require_relative "../support/chat_test_helpers"

class MessagesControllerTest < ActionDispatch::IntegrationTest
  include ChatTestHelpers

  setup do
    @user = create_player("player@example.com")
    sign_in @user
    @challenge = build_challenge(@user)
    answer_all_questions(@challenge, @user)
    @llm = use_fake_llm
  end

  teardown { restore_llm }

  test "creates the chat, the user message and the Tama's answer" do
    assert_difference [ "Chat.count" ], 1 do
      assert_difference "Message.count", 2 do
        post challenge_chat_messages_path(@challenge), params: { message: { content: "What is map?" } }
      end
    end

    assert_redirected_to challenge_path(@challenge, anchor: "chat")
    user_message, answer = @challenge.reload.chat.messages.chronological.to_a
    assert user_message.user?
    assert_equal "What is map?", user_message.content
    assert answer.assistant?
  end

  test "reuses the same chat for the next questions" do
    post challenge_chat_messages_path(@challenge), params: { message: { content: "First" } }

    assert_no_difference "Chat.count" do
      post challenge_chat_messages_path(@challenge), params: { message: { content: "Second" } }
    end
    assert_equal 4, @challenge.reload.chat.messages.count
  end

  test "ignores a role sent in the params" do
    post challenge_chat_messages_path(@challenge),
         params: { message: { content: "Hi", role: "assistant" } }

    assert @challenge.reload.chat.messages.chronological.first.user?
  end

  test "rejects an empty message without calling the AI" do
    assert_no_difference "Message.count" do
      post challenge_chat_messages_path(@challenge), params: { message: { content: "   " } }
    end

    assert_redirected_to challenge_path(@challenge, anchor: "chat")
    assert_nil @llm.question
  end

  test "refuses a new question while the previous one has no answer" do
    chat = Chat.find_or_create_for!(@challenge)
    chat.messages.create!(role: Message::USER_ROLE, content: "Still waiting")

    assert_no_difference "Message.count" do
      post challenge_chat_messages_path(@challenge), params: { message: { content: "Again?" } }
    end

    assert_equal "Your Tama is still answering your previous question.", flash[:alert]
  end

  test "removes the question and shows an alert when the AI fails" do
    use_fake_llm(FakeLlmClient.new(error: RubyLLM::ServerError.new("boom")))

    assert_no_difference "Message.count" do
      post challenge_chat_messages_path(@challenge), params: { message: { content: "Hello?" } }
    end

    assert_redirected_to challenge_path(@challenge, anchor: "chat")
    assert_equal "Your Tama couldn't answer right now. Please try again.", flash[:alert]
  end

  test "redirects to the quiz when the challenge is not completed" do
    unfinished = build_challenge(@user, category: "SQL")

    assert_no_difference "Message.count" do
      post challenge_chat_messages_path(unfinished), params: { message: { content: "Hi" } }
    end

    assert_redirected_to challenge_path(unfinished)
  end

  test "returns 404 for another player's challenge" do
    other = create_player("other@example.com")
    challenge = build_challenge(other)
    answer_all_questions(challenge, other)

    post challenge_chat_messages_path(challenge), params: { message: { content: "Hi" } }

    assert_response :not_found
  end

  test "redirects visitors to the login page" do
    sign_out @user

    post challenge_chat_messages_path(@challenge), params: { message: { content: "Hi" } }

    assert_redirected_to new_user_session_path
  end
end
