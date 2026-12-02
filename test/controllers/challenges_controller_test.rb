require "test_helper"

class ChallengesControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @user = User.create!(email: "player@example.com", password: "password123",
                         tama_name: "Tama", level: 1, xp: 0, satisfaction: 5, feeling: "happy")
    @challenge = @user.challenges.create!(category: "Ruby", level: 1)
    # A challenge is completed once its Challenge::QUESTIONS_COUNT questions are answered
    @questions = Array.new(Challenge::QUESTIONS_COUNT) do |index|
      question = @challenge.questions.create!(content: "Question #{index + 1}?")
      question.answers.create!(content: "Right", score: 1)
      3.times { |i| question.answers.create!(content: "Wrong #{i}", score: 0) }
      question
    end
  end

  # Anonymous visitors must be sent to the login page for every challenge action
  test "create redirects anonymous visitors to login" do
    post challenges_url
    assert_redirected_to new_user_session_url
  end

  test "show redirects anonymous visitors to login" do
    get challenge_url(@challenge)
    assert_redirected_to new_user_session_url
  end

  test "create starts a challenge of five questions from the quiz bank" do
    sign_in @user
    assert_difference -> { @user.challenges.count }, 1 do
      post challenges_url
    end

    challenge = @user.challenges.order(:id).last
    assert_redirected_to challenge_url(challenge)
    assert_equal Challenge::QUESTIONS_COUNT, challenge.questions.count
  end

  test "create chooses quiz difficulty separately from the player's level" do
    @user.update!(level: 3)
    sign_in @user

    post challenges_url

    challenge = @user.challenges.order(:id).last
    assert_redirected_to challenge_url(challenge)
    assert_equal 1, challenge.level
    assert_equal 3, @user.reload.level
  end

  test "show displays the first unanswered question with four answers" do
    sign_in @user
    get challenge_url(@challenge)

    assert_response :success
    assert_select ".qcm-card__title", "Question 1?"
    assert_select ".qcm-answer", 4
  end

  test "show moves on to the next question once one is answered" do
    sign_in @user
    UserAnswer.create!(user: @user, answer: @questions.first.answers.first)
    get challenge_url(@challenge)

    assert_select ".qcm-card__title", "Question 2?"
  end

  test "show displays one result chip per question once every question is answered" do
    sign_in @user
    # First question right, all the others wrong
    @questions.each_with_index do |question, index|
      UserAnswer.create!(user: @user, answer: question.answers.find_by(score: index.zero? ? 1 : 0))
    end
    get challenge_url(@challenge)

    assert_select ".results-chip", Challenge::QUESTIONS_COUNT
    assert_select ".results-chip--correct", 1
    assert_select ".results-chip--wrong", Challenge::QUESTIONS_COUNT - 1
  end

  test "show returns 404 for another user's challenge" do
    other_user = User.create!(email: "other@example.com", password: "password123",
                              tama_name: "Other", level: 1, xp: 0, satisfaction: 5, feeling: "happy")
    sign_in other_user
    get challenge_url(@challenge)

    assert_response :not_found
  end

    test "resume redirects anonymous visitors to login" do
    get resume_challenges_url
    assert_redirected_to new_user_session_url
  end

  test "resume goes back to the unfinished challenge" do
    sign_in @user
    UserAnswer.create!(user: @user, answer: @questions.first.answers.first)
    get resume_challenges_url

    assert_redirected_to challenge_url(@challenge)
  end

  test "resume goes home when every question is answered" do
    sign_in @user
    @questions.each { |question| UserAnswer.create!(user: @user, answer: question.answers.first) }
    get resume_challenges_url

    assert_redirected_to root_url
    assert_equal "You have no challenge to resume.", flash[:alert]
  end

  test "resume only looks at the latest challenge" do
    sign_in @user
    UserAnswer.create!(user: @user, answer: @questions.first.answers.first)
    @user.challenges.create!(category: "SQL", level: 1) # newer one, no question left to answer
    get resume_challenges_url

    assert_redirected_to root_url
  end
end
