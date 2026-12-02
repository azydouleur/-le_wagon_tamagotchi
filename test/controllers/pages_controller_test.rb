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
    assert_select '[aria-label="Satisfaction"][aria-valuenow="50"] .gauge__title', text: "GOOD"
    assert_select "form[action=?] button", challenges_path, text: "PLAY"
  end

  test "the feeling above satisfaction follows the rounded gauge percentage" do
    sign_in @user

    { 0 => "SLEEPY", 15 => "SLEEPY", 16 => "HUNGRY", 40 => "HUNGRY",
      41 => "GOOD", 75 => "GOOD", 76 => "HAPPY", 100 => "HAPPY" }.each do |percent, feeling|
      @user.update!(satisfaction: percent / 10.0)
      get root_url

      assert_select %([aria-label="Satisfaction"][aria-valuenow="#{percent}"] .gauge__title), text: feeling
    end
  end

  test "an unset satisfaction starts at 50 percent and cannot decay below zero" do
    @user.update!(satisfaction: nil)
    sign_in @user
    get root_url
    assert_select '[aria-label="Satisfaction"][aria-valuenow="50"]'

    travel 7.days
    get root_url
    assert_select '[aria-label="Satisfaction"][aria-valuenow="0"] .gauge__title', text: "SLEEPY"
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
