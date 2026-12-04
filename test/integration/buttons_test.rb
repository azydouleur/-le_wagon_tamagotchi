require "test_helper"
require_relative "../support/chat_test_helpers"

# One button style everywhere (components/_buttons.scss).
class ButtonsTest < ActionDispatch::IntegrationTest
  include ChatTestHelpers

  setup do
    @user = create_player("buttons@example.com")
    sign_in @user
    @challenge = build_challenge(@user)
  end

  test "the quiz VALIDATE button uses the shared style" do
    get challenge_path(@challenge)

    assert_select "button.btn-pixel", text: "VALIDATE"
  end

  test "PLAY AGAIN and EXIT sit side by side on the explanation page" do
    answer_all_questions(@challenge, @user)

    get recap_challenge_path(@challenge)

    assert_select ".btn-row .btn-pixel.btn-pixel--compact", 2
    assert_select ".btn-row form button.btn-pixel", text: "PLAY AGAIN"
    assert_select ".btn-row a.btn-pixel[href=?]", root_path, text: "EXIT"
  end

  test "no page uses the old btn-quiz class anymore" do
    answer_all_questions(@challenge, @user)

    [ challenge_path(@challenge), challenge_chat_path(@challenge), recap_challenge_path(@challenge), root_path ].each do |path|
      get path
      assert_select ".btn-quiz", 0, "#{path} still uses .btn-quiz"
    end
  end
end
