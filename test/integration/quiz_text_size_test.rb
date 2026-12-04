require "test_helper"
require_relative "../support/chat_test_helpers"

class QuizTextSizeTest < ActionDispatch::IntegrationTest
  include ChatTestHelpers

  setup do
    @user = create_player("textsize@example.com")
    sign_in @user
  end

  test "a long question and long answers get the smaller sizes" do
    challenge = @user.challenges.create!(category: "Ruby", level: 1)
    Challenge::QUESTIONS_COUNT.times do |index|
      question = challenge.questions.create!(content: "Which non-public visibility allows a Ruby instance method to call a peer object's method through an explicit receiver when both objects belong to the defining class? #{index}")
      question.answers.create!(content: "A protected method can be called with an explicit receiver from another instance", score: Answer::CORRECT_SCORE)
      3.times { |i| question.answers.create!(content: "Short #{i}", score: 0) }
    end

    get challenge_path(challenge)

    assert_select "h1.qcm-card__title--xlong", 1
    assert_select ".qcm-answer__text--xlong", 1
    assert_select ".qcm-answer__text:not(.qcm-answer__text--long):not(.qcm-answer__text--xlong)", 3
  end

  test "a short question keeps the normal size" do
    challenge = build_challenge(@user)

    get challenge_path(challenge)

    assert_select "h1.qcm-card__title", "Question 1?"
    assert_select "h1.qcm-card__title--long, h1.qcm-card__title--xlong", 0
  end
end
