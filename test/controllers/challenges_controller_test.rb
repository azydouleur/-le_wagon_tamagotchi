require "test_helper"

class ChallengesControllerTest < ActionDispatch::IntegrationTest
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
    get challenge_url(1)
    assert_redirected_to new_user_session_url
  end
end
