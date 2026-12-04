class BattlesController < ApplicationController
  rescue_from CodeBattleStore::RoomNotFound, with: :room_not_found
  rescue_from CodeBattle::InvalidMove, with: :invalid_move

  def create
    battle = CodeBattleStore.create(current_user)
    redirect_to battle_path(battle.code), status: :see_other
  end

  def show
    expires_now
    @battle = CodeBattleStore.find(params[:code])
    @joined = @battle.member?(current_user.id)
    @now = Time.current
    @phase = @battle.phase(@now) if @joined
    @winner = @battle.winner(at: @now) if @phase == :finished
  end

  def join
    update_room { |battle| battle.join!(current_user) }
  end

  def ready
    update_room do |battle|
      battle.ready!(current_user.id, match: number(:match), at: Time.current)
    end
  end

  def answer
    update_room do |battle|
      battle.answer!(
        current_user.id, match: number(:match), round: number(:round), choice: number(:choice), at: Time.current
      )
    end
  end

  def advance
    update_room do |battle|
      battle.advance!(current_user.id, match: number(:match), round: number(:round), at: Time.current)
    end
  end

  def rematch
    update_room do |battle|
      battle.rematch!(current_user.id, match: number(:match), at: Time.current)
    end
  end

  private

  def update_room(&)
    battle, changed = CodeBattleStore.update(params[:code], &)
    Turbo::StreamsChannel.broadcast_refresh_to(*battle.stream) if changed
    redirect_to battle_path(battle.code), status: :see_other
  end

  def number(key)
    Integer(params[key].to_s, 10, exception: false)
  end

  def room_not_found
    redirect_to root_path, alert: "This battle is no longer available. Create a new one.", status: :see_other
  end

  def invalid_move(error)
    redirect_to battle_path(params[:code]), alert: error.message, status: :see_other
  end
end
