require "test_helper"

class ChatTest < ActiveSupport::TestCase
  # test "the truth" do
  #   assert true
  # end
  setup do
    # Records built inline so we don't depend on other developers' fixtures.
    @user = User.create!(
      email: "chat_test@example.com", password: "password",
      tama_name: "Pixel", feeling: "happy", level: 1, xp: 0, satisfaction: 50
    )
    @challenge = Challenge.create!(user: @user, category: "Ruby", level: 1)
  end

  test "find_or_create_for! creates a chat with a default title" do
    chat = Chat.find_or_create_for!(@challenge)

    assert chat.persisted?
    assert_equal @challenge, chat.challenge
    assert_equal "Ruby debrief", chat.title
  end

  test "find_or_create_for! returns the same chat when called twice" do
    first = Chat.find_or_create_for!(@challenge)

    assert_no_difference "Chat.count" do
      second = Chat.find_or_create_for!(@challenge)
      assert_equal first, second
    end
  end

  test "a second chat for the same challenge is invalid" do
    Chat.find_or_create_for!(@challenge)
    duplicate = Chat.new(challenge: @challenge, title: "Duplicate")

    assert_not duplicate.valid?
    assert_includes duplicate.errors[:challenge_id], "has already been taken"
  end

  test "destroying a chat destroys its messages" do
    chat = Chat.find_or_create_for!(@challenge)
    chat.messages.create!(role: Message::USER_ROLE, content: "Hello")

    assert_difference "Message.count", -1 do
      chat.destroy
    end
  end

  test "awaiting_reply? is false for a new chat" do
    assert_not Chat.find_or_create_for!(@challenge).awaiting_reply?
  end

  test "awaiting_reply? is true while the last question has no answer" do
    chat = Chat.find_or_create_for!(@challenge)
    chat.messages.create!(role: Message::USER_ROLE, content: "What is map?")

    assert chat.awaiting_reply?
  end

  test "awaiting_reply? is true while the answer is still empty" do
    chat = Chat.find_or_create_for!(@challenge)
    chat.messages.create!(role: Message::USER_ROLE, content: "What is map?")
    chat.messages.create!(role: Message::ASSISTANT_ROLE, content: "")

    assert chat.awaiting_reply?
  end

  test "awaiting_reply? is false once the Tama has answered" do
    chat = Chat.find_or_create_for!(@challenge)
    chat.messages.create!(role: Message::USER_ROLE, content: "What is map?")
    chat.messages.create!(role: Message::ASSISTANT_ROLE, content: "It transforms each element.")

    assert_not chat.awaiting_reply?
  end

  test "awaiting_reply? stops blocking the chat after the pending timeout" do
    chat = Chat.find_or_create_for!(@challenge)
    chat.messages.create!(role: Message::USER_ROLE, content: "What is map?")
    chat.messages.create!(role: Message::ASSISTANT_ROLE, content: "")

    travel Chat::PENDING_TIMEOUT + 1.second do
      assert_not chat.awaiting_reply?
    end
  end
end
