require "test_helper"

class CodeBattleStoreTest < ActiveSupport::TestCase
  test "concurrent answers are both retained" do
    player_info = Data.define(:id, :tama_name)
    host = player_info.new(1, "Host")
    guest = player_info.new(2, "Guest")
    battle = CodeBattleStore.create(host)
    now = Time.current
    CodeBattleStore.update(battle.code) do |room|
      room.join!(guest)
      room.ready!(host.id, match: 1, at: now)
      room.ready!(guest.id, match: 1, at: now)
    end

    [ host, guest ].map do |player|
      Thread.new do
        CodeBattleStore.update(battle.code) do |room|
          room.answer!(player.id, match: 1, round: 0, choice: room.prompt.correct_choice, at: now)
        end
      end
    end.each(&:value)

    result = CodeBattleStore.find(battle.code)
    assert_equal :review, result.phase(now)
    assert_equal 1, result.score_for(host.id, at: now)
    assert_equal 1, result.score_for(guest.id, at: now)
  end
end
