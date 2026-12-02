# Turns the player's stats into a fill percentage (0-100) for the two gauges.
module DashboardHelper
  # TODO: confirm both scales with the gamification developer.
  MAX_SATISFACTION = 10
  XP_PER_LEVEL = 100

  def satisfaction_percent(user)
    gauge_percent(user.satisfaction.to_f, MAX_SATISFACTION)
  end

  # Progress inside the current level: XP left over after the completed levels
  def xp_percent(user)
    gauge_percent(user.xp.to_i % XP_PER_LEVEL, XP_PER_LEVEL)
  end

  def gauge_percent(value, max)
    (value / max.to_f * 100).clamp(0, 100).round
  end
end
