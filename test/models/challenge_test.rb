require "test_helper"

class ChallengeTest < ActiveSupport::TestCase
  setup do
    @user = create_user
  end

  def build_challenge(**attributes)
    Challenge.new({ user: @user, category: "Ruby", level: 1 }.merge(attributes))
  end

  test "is valid with a known category and level" do
    assert build_challenge.valid?
  end

  test "accepts every allowed category" do
    Challenge::CATEGORIES.each do |category|
      assert build_challenge(category: category).valid?, "#{category} should be valid"
    end
  end

  test "is invalid without a category" do
    assert_not build_challenge(category: nil).valid?
  end

  test "is invalid with an unknown category" do
    assert_not build_challenge(category: "Banana").valid?
  end

  test "is invalid without a level" do
    assert_not build_challenge(level: nil).valid?
  end

  test "is invalid with a level outside the allowed range" do
    assert_not build_challenge(level: 0).valid?
    assert_not build_challenge(level: 4).valid?
  end

  test "tracks the current question, the score and the completion" do
    challenge = ChallengeBuilder.new(user: @user, category: "Ruby", level: 1).call
    assert_not challenge.completed?

    challenge.questions.order(:id).each_with_index do |question, index|
      assert_equal question, challenge.current_question
      # Answer the first two questions correctly, the others wrongly.
      score = index < 2 ? Answer::CORRECT_SCORE : 0
      UserAnswer.create!(user: @user, answer: question.answers.find_by!(score: score))
    end

    assert_nil challenge.current_question
    assert challenge.completed?
    assert_equal Challenge::QUESTIONS_COUNT, challenge.answered_count
    assert_equal 2, challenge.score
  end

  test "counts old duplicate correct answers as one point" do
    challenge = build_challenge
    challenge.save!
    question = challenge.questions.create!(content: "What does #map return?")
    answer = question.answers.create!(content: "An array", score: Answer::CORRECT_SCORE)
    UserAnswer.create!(user: @user, answer: answer)

    # Reproduce data written before duplicate submissions were guarded.
    UserAnswer.insert_all!([{ user_id: @user.id, answer_id: answer.id }])

    assert_equal 2, challenge.correct_answers.count
    assert_equal 1, challenge.score
  end

  test "a challenge without questions is not completed" do
    assert_not build_challenge.tap(&:save!).completed?
  end

  def create_user
    User.create!(
      email: "player@example.com", password: "password123", tama_name: "Tama",
      feeling: "happy", level: 1, xp: 0, satisfaction: 50
    )
  end
end
