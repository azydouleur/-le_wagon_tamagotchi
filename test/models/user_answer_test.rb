require "test_helper"

class UserAnswerTest < ActiveSupport::TestCase
  setup do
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

  test "correct? follows the score of the chosen answer" do
    assert UserAnswer.new(user: @user, answer: @correct).correct?
    assert_not UserAnswer.new(user: @user, answer: @wrong).correct?
  end

  test "gives access to its question" do
    assert_equal @question, UserAnswer.create!(user: @user, answer: @correct).question
  end

  test "is invalid for an answer of another user's challenge" do
    other = User.create!(
      email: "other@example.com", password: "password123", tama_name: "Other",
      feeling: "happy", level: 1, xp: 0, satisfaction: 50
    )
    user_answer = UserAnswer.new(user: other, answer: @correct)

    assert_not user_answer.valid?
    assert_includes user_answer.errors[:answer], "does not belong to one of your challenges"
  end

  test "is invalid when the question has already been answered" do
    UserAnswer.create!(user: @user, answer: @wrong)
    user_answer = UserAnswer.new(user: @user, answer: @correct)

    assert_not user_answer.valid?
    assert_includes user_answer.errors[:base], "This question has already been answered"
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

    assert_not user_answer.update(answer: @correct)
    assert_includes user_answer.errors[:answer], "cannot be changed once validated"
  end
end
