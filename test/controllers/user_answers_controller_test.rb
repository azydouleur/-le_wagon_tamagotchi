require "test_helper"

class UserAnswersControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @user = User.create!(email: "player@example.com", password: "password123",
                         tama_name: "Tama", level: 1, xp: 0, satisfaction: 5, feeling: "happy")
    @challenge = @user.challenges.create!(category: "Ruby", level: 1)
    @question = @challenge.questions.create!(content: "Which method transforms each element?")
    @correct_answer = @question.answers.create!(content: "Map", score: 1)
    @wrong_answer = @question.answers.create!(content: "Each", score: 0)
    sign_in @user
  end

  test "anonymous visitors are redirected to login" do
    sign_out @user
    post challenge_user_answers_url(@challenge), params: { user_answer: { answer_id: @correct_answer.id } }
    assert_redirected_to new_user_session_url
  end

  test "a correct answer is saved and gives 10 XP" do
    assert_difference "UserAnswer.count", 1 do
      assert_difference -> { @user.reload.xp }, 10 do
        post challenge_user_answers_url(@challenge), params: { user_answer: { answer_id: @correct_answer.id } }
      end
    end
    assert_redirected_to challenge_url(@challenge)
  end

  test "a wrong answer is saved and gives no XP" do
    assert_difference "UserAnswer.count", 1 do
      assert_no_difference -> { @user.reload.xp } do
        post challenge_user_answers_url(@challenge), params: { user_answer: { answer_id: @wrong_answer.id } }
      end
    end
  end

  test "answering the same question twice does not save again nor give XP twice" do
    post challenge_user_answers_url(@challenge), params: { user_answer: { answer_id: @correct_answer.id } }

    assert_no_difference "UserAnswer.count" do
      assert_no_difference -> { @user.reload.xp } do
        post challenge_user_answers_url(@challenge), params: { user_answer: { answer_id: @correct_answer.id } }
      end
    end
    assert_equal "This question was already answered.", flash[:alert]
  end

  test "an answer from another user's challenge is rejected" do
    other_user = User.create!(email: "other@example.com", password: "password123",
                              tama_name: "Other", level: 1, xp: 0, satisfaction: 5, feeling: "happy")
    other_challenge = other_user.challenges.create!(category: "Ruby", level: 1)
    other_question = other_challenge.questions.create!(content: "Another question")
    other_answer = other_question.answers.create!(content: "Map", score: 1)

    assert_no_difference "UserAnswer.count" do
      post challenge_user_answers_url(@challenge), params: { user_answer: { answer_id: other_answer.id } }
    end
    assert_equal "Please choose an answer.", flash[:alert]
  end

  test "submitting without choosing an answer saves nothing" do
    assert_no_difference "UserAnswer.count" do
      post challenge_user_answers_url(@challenge)
    end
    assert_equal "Please choose an answer.", flash[:alert]
  end
end
