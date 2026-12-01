
require "test_helper"

class UserAnswerXpTest < ActiveSupport::TestCase
  setup do
    @user = User.create!(
      email: "xp@example.com",
      password: "password123",
      tama_name: "Tama",
      feeling: "happy",
      level: 1,
      xp: 0,
      satisfaction: 50
    )

    @bank = {
      "Ruby" => {
        1 => ChallengeBuilder.bank["Ruby"][1].first(5)
      }
    }
  end

  test "first correct answer is eligible for xp" do
    user_answer = submit_answer(score: 1)

    assert user_answer.xp_eligible?
  end

  test "incorrect answer is not eligible for xp" do
    user_answer = submit_answer(score: 0)

    assert_not user_answer.xp_eligible?
  end

  test "correct answer after a failure is eligible for xp" do
    submit_answer(score: 0)

    user_answer = submit_answer(score: 1)

    assert user_answer.xp_eligible?
  end

  test "repeated correct answer is not eligible for xp" do
    first_answer = submit_answer(score: 1)
    second_answer = submit_answer(score: 1)

    assert first_answer.xp_eligible?
    assert_not second_answer.xp_eligible?
  end

  private

  def submit_answer(score:)
    challenge = ChallengeBuilder.new(
      user: @user,
      category: "Ruby",
      level: 1,
      bank: @bank
    ).call

    content = @bank["Ruby"][1].first["question"]

    question = challenge.questions.find_by!(
      content: content
    )

    answer = question.answers.find_by!(
      score: score
    )

    UserAnswer.create!(
      user: @user,
      answer: answer
    )
  end
end
