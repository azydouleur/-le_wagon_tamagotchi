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
  end

  test "should get create" do
    get challenges_create_url
    assert_response :success
  end

  test "should get show" do
    get challenges_show_url
    assert_response :success
  end
end
