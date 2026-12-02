require "test_helper"

class PagesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(email: "player@example.com", password: "password123",
                         tama_name: "Tama", level: 1, xp: 30, satisfaction: 5, feeling: "happy")
  end

  test "visitors see the welcome page" do
    get root_url
    assert_response :success
    assert_select ".home"
  end

  test "signed-in players see the dashboard with two gauges and a play button" do
    sign_in @user
    get root_url

    assert_response :success
    assert_select ".gauge", 2
    assert_select "form[action=?] button", challenges_path, text: "PLAY"
  end

  test "dashboard offers to resume only when a challenge is unfinished" do
    sign_in @user
    get root_url
    assert_select "a[href=?]", resume_challenges_path, count: 0

    challenge = @user.challenges.create!(category: "Ruby", level: 1)
    question = challenge.questions.create!(content: "Question?")
    question.answers.create!(content: "Answer", score: 1)
    get root_url

    assert_select "a[href=?]", resume_challenges_path
  end
end
