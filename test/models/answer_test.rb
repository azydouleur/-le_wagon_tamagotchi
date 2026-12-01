require "test_helper"

class AnswerTest < ActiveSupport::TestCase
  setup do
    user = create_user
    challenge = Challenge.create!(user: user, category: "Ruby", level: 1)
    @question = Question.create!(challenge: challenge, content: "What does #map return?")
  end

  test "is valid with content and a score of 0 or 1" do
    assert Answer.new(question: @question, content: "An array", score: 1).valid?
    assert Answer.new(question: @question, content: "A hash", score: 0).valid?
  end

  test "is invalid without content" do
    assert_not Answer.new(question: @question, content: "", score: 0).valid?
  end

  test "is invalid without a score or with a score other than 0 or 1" do
    assert_not Answer.new(question: @question, content: "An array", score: nil).valid?
    assert_not Answer.new(question: @question, content: "An array", score: 2).valid?
  end

  test "is invalid when the same content already exists for the question" do
    Answer.create!(question: @question, content: "An array", score: 1)
    assert_not Answer.new(question: @question, content: "An array", score: 0).valid?
  end

  test "allows the same content on a different question" do
    other_question = Question.create!(challenge: @question.challenge, content: "What does #select return?")
    Answer.create!(question: @question, content: "An array", score: 1)
    assert Answer.new(question: other_question, content: "An array", score: 1).valid?
  end

  test "is invalid when the question already has a correct answer" do
    Answer.create!(question: @question, content: "An array", score: 1)
    assert_not Answer.new(question: @question, content: "A new array", score: 1).valid?
    assert Answer.new(question: @question, content: "A hash", score: 0).valid?
  end

  test "is invalid when the question already has #{Question::ANSWERS_COUNT} answers" do
    Answer.create!(question: @question, content: "An array", score: 1)
    (Question::ANSWERS_COUNT - 1).times { |i| Answer.create!(question: @question, content: "Wrong #{i}", score: 0) }
    assert_not Answer.new(question: @question, content: "One too many", score: 0).valid?
  end

  test "correct? is true only for the correct answer" do
    assert Answer.new(score: 1).correct?
    assert_not Answer.new(score: 0).correct?
  end

  def create_user
    User.create!(
      email: "player@example.com", password: "password123", tama_name: "Tama",
      feeling: "happy", level: 1, xp: 0, satisfaction: 50
    )
  end
end
