# Turns the player's XP into a fill percentage (0-100).
module DashboardHelper
  # TODO: confirm this scale with the gamification developer.
  XP_PER_LEVEL = 100

  # Progress inside the current level: XP left over after the completed levels
  def xp_percent(user)
    gauge_percent(user.xp.to_i % XP_PER_LEVEL, XP_PER_LEVEL)
  end

  # What the pet says in its speech bubble, depending on its mood
  TAMA_SPEECH = {
    "SLEEPY" => "Zzz… wake me up with a quiz!",
    "HUNGRY" => "I'm getting hungry… one quiz?",
    "GOOD" => "Ready to learn something new?",
    "HAPPY" => "Best day ever! Let's keep going!"
  }.freeze

  def tama_speech(feeling)
    TAMA_SPEECH.fetch(feeling, TAMA_SPEECH["GOOD"])
  end

  # Short date for the recap notes: "today", "yesterday" or "3 Dec"
  def recap_day(time)
    date = time.to_date
    return "today" if date == Date.current
    return "yesterday" if date == Date.yesterday

    date.strftime("%-d %b")
  end

  def gauge_percent(value, max)
    (value / max.to_f * 100).clamp(0, 100).round
  end
end
