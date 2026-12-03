require "test_helper"
require_relative "../support/chat_test_helpers"

class ChallengesRecapTest < ActionDispatch::IntegrationTest
  include ChatTestHelpers

  setup do
    @user = create_player("recap@example.com")
    @challenge = build_challenge(@user)
    @original_recap_factory = RecapWriter.client_factory
    sign_in @user
  end

  teardown { RecapWriter.client_factory = @original_recap_factory }

  def fake_recap(**options)
    client = FakeLlmClient.new(**options)
    RecapWriter.client_factory = -> { client }
    client
  end

  test "recap shows the card and lazy loads the explanation" do
    answer_all_questions(@challenge, @user)
    get recap_challenge_url(@challenge)

    assert_select ".qcm-card__title", "Explanations"
    assert_select "turbo-frame#explanation[src=?]", explanation_challenge_path(@challenge)
    assert_select "a[href=?]", root_path, "EXIT"
  end

  test "explanation uses the quiz results and the chat" do
    answer_all_questions(@challenge, @user)
    Chat.find_or_create_for!(@challenge).messages.create!(role: Message::USER_ROLE, content: "What is map?")
    client = fake_recap(reply: "Here is why.")

    get explanation_challenge_url(@challenge)

    assert_select "turbo-frame#explanation", /Here is why/
    assert_includes client.question, "(wrong)"
    assert_includes client.question, "user: What is map?"
  end

  test "explanation offers a retry when the AI fails" do
    answer_all_questions(@challenge, @user)
    fake_recap(error: Faraday::ConnectionFailed.new("offline"))

    get explanation_challenge_url(@challenge)

    assert_select "turbo-frame#explanation a", "Try again"
  end

  test "recap is closed while questions remain" do
    get recap_challenge_url(@challenge)

    assert_redirected_to challenge_url(@challenge)
  end

  test "play again starts a new challenge in the same category and level" do
    answer_all_questions(@challenge, @user)

    assert_difference -> { @user.challenges.count }, 1 do
      post replay_challenge_url(@challenge)
    end

    replay = @user.challenges.order(:id).last
    assert_equal [ @challenge.category, @challenge.level ], [ replay.category, replay.level ]
    assert_redirected_to challenge_url(replay)
  end
end
