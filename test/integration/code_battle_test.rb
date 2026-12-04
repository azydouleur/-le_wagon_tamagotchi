require "test_helper"

class CodeBattleTest < ActionDispatch::IntegrationTest
  setup do
    @host = User.create!(email: "host@example.com", password: "pass1234", tama_name: "Host")
    @guest = User.create!(email: "guest@example.com", password: "pass1234", tama_name: "Guest")
    @host_session = session_for(@host)
    @guest_session = session_for(@guest)
    @host_session.post battles_path
    assert_equal 303, @host_session.response.status
    @room_path = URI.parse(@host_session.response.location).path
    @code = @room_path.split("/").last
  end

  test "two accounts can finish a private duel and replay with fresh questions" do
    connect_players
    first_prompts = []

    Challenge::QUESTIONS_COUNT.times do |round|
      @host_session.get @room_path
      @guest_session.get @room_path
      question = board(@host_session).at_css("#battle-question").text
      assert_equal question, board(@guest_session).at_css("#battle-question").text
      assert_equal choices(@host_session), choices(@guest_session)
      assert_equal Question::ANSWERS_COUNT, choices(@host_session).size
      first_prompts << CodeBattleStore.find(@code).prompt.id

      correct = CodeBattleStore.find(@code).prompt.correct_choice
      answer(@host_session, round, correct)
      @host_session.follow_redirect!
      assert_includes board(@host_session).text, "Answer locked"
      assert_equal "question", board(@host_session)["data-battle-phase"]
      refute_includes board(@host_session).text, "Correct answer"
      if round.zero?
        answer(@host_session, round, (correct + 1) % Question::ANSWERS_COUNT)
        assert_equal "Your answer is already locked in.", @host_session.request.flash[:alert]
        assert_equal 0, CodeBattleStore.find(@code).score_for(@host.id, at: Time.current)
      end

      answer(@guest_session, round, (correct + 1) % Question::ANSWERS_COUNT)
      @guest_session.follow_redirect!
      assert_includes board(@guest_session).text, "Correct answer"

      next if round == Challenge::QUESTIONS_COUNT - 1

      @host_session.post advance_battle_path(@code), params: { match: 1, round: round }
      assert_equal round, CodeBattleStore.find(@code).round_index
      @guest_session.post advance_battle_path(@code), params: { match: 1, round: round }
      assert_equal round + 1, CodeBattleStore.find(@code).round_index
    end

    @host_session.get @room_path
    assert_includes board(@host_session).text, "Host wins!"
    assert_equal "finished", board(@guest_session)["data-battle-phase"]
    assert_equal ["5 points", "0 points"], document(@host_session).css(".battle-page__score").map(&:text)
    assert_empty @host.reload.challenges
    assert_empty @guest.reload.user_answers

    @host_session.post rematch_battle_path(@code), params: { match: 1 }
    assert_equal 1, CodeBattleStore.find(@code).match_number
    @guest_session.post rematch_battle_path(@code), params: { match: 1 }
    @guest_session.follow_redirect!
    assert_equal "question", board(@guest_session)["data-battle-phase"]
    assert_equal 2, CodeBattleStore.find(@code).match_number
    refute_includes first_prompts, CodeBattleStore.find(@code).prompt.id
    assert_equal ["0 points", "0 points"], document(@guest_session).css(".battle-page__score").map(&:text)

    answer(@host_session, 0, 0, match: 1)
    refute CodeBattleStore.find(@code).answered?(@host.id)
  end

  test "a spectator needs an account and cannot read or join a full battle" do
    visitor = open_session
    visitor.get @room_path
    assert_equal new_user_session_path, URI.parse(visitor.response.location).path

    connect_players
    outsider = session_for(User.create!(email: "outsider@example.com", password: "pass1234", tama_name: "Outsider"))
    outsider.get @room_path
    assert_equal "full", board(outsider)["data-battle-phase"]
    assert_nil document(outsider).at_css("turbo-cable-stream-source")
    assert_nil board(outsider).at_css("#battle-question")

    outsider.post join_battle_path(@code)
    assert_equal "This battle already has two players.", outsider.request.flash[:alert]
    answer(outsider, 0, 0)
    assert_equal "Join this battle to play.", outsider.request.flash[:alert]
  end

  test "time runs out on the server and late answers cannot change the score" do
    freeze_time do
      started = Time.current
      connect_players
      correct = CodeBattleStore.find(@code).prompt.correct_choice
      answer(@host_session, 0, Question::ANSWERS_COUNT)
      assert_equal "Choose one of the answers.", @host_session.request.flash[:alert]

      travel_to(started + CodeBattle::ROUND_DURATION - 1.second)
      answer(@host_session, 0, correct)
      assert CodeBattleStore.find(@code).answered?(@host.id)

      travel_to(started + CodeBattle::ROUND_DURATION)
      @guest_session.get @room_path
      assert_equal "review", board(@guest_session)["data-battle-phase"]
      assert_includes board(@guest_session).text, "Time ran out for you."
      answer(@guest_session, 0, correct)
      refute CodeBattleStore.find(@code).answered?(@guest.id)
      assert_equal 0, CodeBattleStore.find(@code).score_for(@guest.id, at: Time.current)
      assert_equal 1, CodeBattleStore.find(@code).score_for(@host.id, at: Time.current)
    end
  end

  private

  def session_for(user)
    open_session do |session|
      session.post user_session_path, params: { user: { email: user.email, password: "pass1234" } }
      assert_equal root_path, URI.parse(session.response.location).path
    end
  end

  def connect_players
    @host_session.get @room_path
    assert_equal @room_path, URI.parse(board(@host_session).at_css("#battle_invite")["value"]).path
    @guest_session.get @room_path
    assert_equal "invite", board(@guest_session)["data-battle-phase"]
    assert_nil document(@guest_session).at_css("turbo-cable-stream-source")

    @guest_session.post join_battle_path(@code)
    @host_session.post ready_battle_path(@code), params: { match: 1 }
    assert_equal :lobby, CodeBattleStore.find(@code).phase(Time.current)
    @guest_session.post ready_battle_path(@code), params: { match: 1 }
    assert_equal :question, CodeBattleStore.find(@code).phase(Time.current)
  end

  def answer(session, round, choice, match: 1)
    session.post answer_battle_path(@code), params: { match: match, round: round, choice: choice }
  end

  def document(session)
    Nokogiri::HTML(session.response.body)
  end

  def board(session)
    document(session).at_css("#battle-board")
  end

  def choices(session)
    board(session).css(".qcm-answer__text").map(&:text)
  end
end
