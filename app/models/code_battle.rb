class CodeBattle
  PLAYER_LIMIT = 2
  ROUND_DURATION = 30.seconds

  Player = Data.define(:id, :name)
  class InvalidMove < StandardError; end

  attr_reader :code, :players, :match_number, :round_index

  def initialize(code:, host:)
    @code = code
    @players = [Player.new(id: host.id, name: host.tama_name.presence || "Player 1")]
    @match_number = 1
    prepare_match
  end

  def stream = ["code-battle", code]

  def member?(player_id)
    players.any? { |player| player.id == player_id }
  end

  def full? = players.size == PLAYER_LIMIT

  def join!(user)
    return if member?(user.id)
    raise InvalidMove, "This battle already has two players." if full?

    players << Player.new(id: user.id, name: user.tama_name.presence || "Player 2")
  end

  def phase(at)
    return :lobby unless @deadline
    return :question if at < @deadline && current_answers.size < PLAYER_LIMIT

    round_index == question_count - 1 ? :finished : :review
  end

  def confirmed?(player_id) = @confirmations.include?(player_id)

  def ready!(player_id, match:, at:)
    check_move!(player_id, match, :lobby, at)
    raise InvalidMove, "Wait for a second player to join." unless full?

    confirm(player_id) { start_round(at) }
  end

  def prompt = @prompts.fetch(round_index)
  def question_count = @prompts.size
  def milliseconds_left(at) = [(@deadline - at) * 1_000, 0].max.ceil
  def answered?(player_id) = current_answers.key?(player_id)
  def correct?(player_id) = current_answers[player_id] == prompt.correct_choice

  def answer!(player_id, match:, round:, choice:, at:)
    check_move!(player_id, match, :question, at, round: round)
    unless choice.is_a?(Integer) && choice.between?(0, prompt.choices.size - 1)
      raise InvalidMove, "Choose one of the answers."
    end
    raise InvalidMove, "Your answer is already locked in." if answered?(player_id)

    current_answers[player_id] = choice
    self
  end

  def advance!(player_id, match:, round:, at:)
    check_move!(player_id, match, :review, at, round: round)
    confirm(player_id) do
      @round_index += 1
      start_round(at)
    end
  end

  def rematch!(player_id, match:, at:)
    check_move!(player_id, match, :finished, at)
    confirm(player_id) do
      @match_number += 1
      prepare_match(excluding: @prompts.map(&:id))
      start_round(at)
    end
  end

  def score_for(player_id, at:)
    revealed_rounds = round_index + (%i[review finished].include?(phase(at)) ? 1 : 0)
    @answers.first(revealed_rounds).each_with_index.count do |answers, index|
      answers[player_id] == @prompts[index].correct_choice
    end
  end

  def winner(at:)
    first, second = players
    first_score = score_for(first.id, at: at)
    second_score = score_for(second.id, at: at)
    return if first_score == second_score

    first_score > second_score ? first : second
  end

  private

  def prepare_match(excluding: [])
    @prompts = CodeBattleDeck.draw(excluding: excluding)
    @answers = Array.new(question_count) { {} }
    @round_index = 0
    @deadline = nil
    @confirmations = []
  end

  def start_round(at)
    @deadline = at + ROUND_DURATION
    @confirmations = []
  end

  def current_answers = @answers.fetch(round_index)

  def check_move!(player_id, match, expected_phase, at, round: round_index)
    raise InvalidMove, "Join this battle to play." unless member?(player_id)
    return if match == match_number && round == round_index && phase(at) == expected_phase

    raise InvalidMove, "The battle has moved on. Check the current round."
  end

  def confirm(player_id)
    return if confirmed?(player_id)

    @confirmations << player_id
    yield if @confirmations.size == PLAYER_LIMIT
    self
  end
end
