require "test_helper"

class QuestionTest < ActiveSupport::TestCase
  setup do
    user = create_user
    @challenge = Challenge.create!(user: user, category: "Ruby", level: 1)
  end

  test "is valid with content" do
    assert Question.new(challenge: @challenge, content: "What does #map return?").valid?
  end

  test "is invalid without content" do
    assert_not Question.new(challenge: @challenge, content: "").valid?
  end

  test "is invalid when the challenge already has #{Challenge::QUESTIONS_COUNT} questions" do
    Challenge::QUESTIONS_COUNT.times { |i| Question.create!(challenge: @challenge, content: "Question #{i}") }
    assert_not Question.new(challenge: @challenge, content: "One too many").valid?
  end

  def create_user
    User.create!(
      email: "player@example.com", password: "password123", tama_name: "Tama",
      feeling: "happy", level: 1, xp: 0, satisfaction: 50
    )
  end
end
