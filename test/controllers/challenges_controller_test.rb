require "test_helper"

class ChallengesControllerTest < ActionDispatch::IntegrationTest
  test "create redirects anonymous visitors to login" do
    post challenges_url
    assert_redirected_to new_user_session_url
  end

  test "show redirects anonymous visitors to login" do
    get challenge_url(1)
    assert_redirected_to new_user_session_url
  end
end
