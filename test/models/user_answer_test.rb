require "test_helper"

class UserAnswerTest < ActiveSupport::TestCase
  setup do
    @user = User.create!(email: "player@example.com", password: "password123",
                         tama_name: "Tama", level: 1, xp: 0, satisfaction: 5, feeling: "happy")
    @challenge = @user.challenges.create!(category: "Ruby", level: 1)
    @question = @challenge.questions.create!(content: "Which method transforms each element?")
    @correct_answer = @question.answers.create!(content: "Map", score: 1)
    @wrong_answer = @question.answers.create!(content: "Each", score: 0)
  end

  test "is valid with an answer from the user's own challenge" do
    assert UserAnswer.new(user: @user, answer: @correct_answer).valid?
  end

  test "correct? is true for a score of 1" do
    assert UserAnswer.new(user: @user, answer: @correct_answer).correct?
  end

  test "correct? is false for a score of 0" do
    assert_not UserAnswer.new(user: @user, answer: @wrong_answer).correct?
  end

  test "cannot answer the same question twice" do
    UserAnswer.create!(user: @user, answer: @wrong_answer)
    second = UserAnswer.new(user: @user, answer: @correct_answer)

    assert_not second.valid?
    assert_includes second.errors[:base], "This question has already been answered"
  end

  test "cannot be modified once validated" do
    user_answer = UserAnswer.create!(user: @user, answer: @wrong_answer)

    assert_not user_answer.update(answer: @correct_answer)
    assert_includes user_answer.errors[:base], "A validated answer cannot be modified"
  end

  test "cannot answer a question from another user's challenge" do
    other_user = User.create!(email: "other@example.com", password: "password123",
                              tama_name: "Other", level: 1, xp: 0, satisfaction: 5, feeling: "happy")
    user_answer = UserAnswer.new(user: other_user, answer: @correct_answer)

    assert_not user_answer.valid?
    assert_includes user_answer.errors[:base], "This question does not belong to your challenge"
    @user = User.create!(
      email: "player@example.com", password: "password123", tama_name: "Tama",
      feeling: "happy", level: 1, xp: 0, satisfaction: 50
    )
    challenge = Challenge.create!(user: @user, category: "Ruby", level: 1)
    @question = Question.create!(challenge: challenge, content: "What does #map return?")
    @correct = Answer.create!(question: @question, content: "An array", score: 1)
    @wrong = Answer.create!(question: @question, content: "A hash", score: 0)
  end

  test "is valid for an answer of the user's own challenge" do
    assert UserAnswer.new(user: @user, answer: @correct).valid?
  end

  test "is invalid for an answer of another user's challenge" do
    other = User.create!(
      email: "other@example.com", password: "password123", tama_name: "Other",
      feeling: "happy", level: 1, xp: 0, satisfaction: 50
    )
    assert_not UserAnswer.new(user: other, answer: @correct).valid?
  end

  test "is invalid when the question has already been answered" do
    UserAnswer.create!(user: @user, answer: @wrong)
    assert_not UserAnswer.new(user: @user, answer: @correct).valid?
  end

  test "checks for a duplicate again at insertion time" do
    second_submission = UserAnswer.new(user: @user, answer: @correct)
    assert second_submission.valid?
    first_submission = UserAnswer.create!(user: @user, answer: @wrong)

    # The second submission already passed validation before the first insert.
    assert_no_difference "UserAnswer.count" do
      assert_not second_submission.save(validate: false)
    end
    assert_equal first_submission, @user.user_answers.find_by!(answer: @wrong)
    assert_includes second_submission.errors[:base], "This question has already been answered"
  end

  test "a validated answer cannot be changed" do
    user_answer = UserAnswer.create!(user: @user, answer: @wrong)
    user_answer.answer = @correct
    assert_not user_answer.valid?
  end
end
