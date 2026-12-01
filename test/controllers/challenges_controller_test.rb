require "test_helper"

class ChallengesControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @user = User.create!(email: "player@example.com", password: "password123",
                         tama_name: "Tama", level: 1, xp: 0, satisfaction: 5, feeling: "happy")
    @challenge = @user.challenges.create!(category: "Ruby", level: 1)
    @question_one = @challenge.questions.create!(content: "First question?")
    @question_two = @challenge.questions.create!(content: "Second question?")
    [@question_one, @question_two].each do |question|
      question.answers.create!(content: "Right", score: 1)
      3.times { |i| question.answers.create!(content: "Wrong #{i}", score: 0) }
    end
  end

  # Anonymous visitors must be sent to the login page for every challenge action
  # Every page requires a signed-in user (authenticate_user! in ApplicationController)
  setup do
    user = User.create!(
      email: "player@example.com", password: "password123", tama_name: "Tama",
      feeling: "happy", level: 1, xp: 0, satisfaction: 50
    )
    sign_in user
  end

  test "should get new" do
    get challenges_new_url
    assert_response :success
  test "create redirects anonymous visitors to login" do
    post challenges_url
    assert_redirected_to new_user_session_url
  end

  test "show redirects anonymous visitors to login" do
    get challenge_url(@challenge)
    assert_redirected_to new_user_session_url
  end

  test "create starts a challenge for the signed-in user" do
    sign_in @user
    assert_difference -> { @user.challenges.count }, 1 do
      post challenges_url
    end
    assert_redirected_to challenge_url(@user.challenges.order(:id).last)
  end

  test "show displays the first unanswered question with four answers" do
    sign_in @user
    get challenge_url(@challenge)

    assert_response :success
    assert_select ".qcm-card__title", "First question?"
    assert_select ".qcm-answer", 4
  end

  test "show moves on to the next question once one is answered" do
    sign_in @user
    UserAnswer.create!(user: @user, answer: @question_one.answers.first)
    get challenge_url(@challenge)

    assert_select ".qcm-card__title", "Second question?"
  end

  test "show displays one result chip per question once every question is answered" do
    sign_in @user
    UserAnswer.create!(user: @user, answer: @question_one.answers.find_by(score: 1))
    UserAnswer.create!(user: @user, answer: @question_two.answers.find_by(score: 0))
    get challenge_url(@challenge)

    assert_select ".results-chip", 2
    assert_select ".results-chip--correct", 1
    assert_select ".results-chip--wrong", 1
  end

  test "show returns 404 for another user's challenge" do
    other_user = User.create!(email: "other@example.com", password: "password123",
                              tama_name: "Other", level: 1, xp: 0, satisfaction: 5, feeling: "happy")
    sign_in other_user
    get challenge_url(@challenge)

    assert_response :not_found
  end
end
