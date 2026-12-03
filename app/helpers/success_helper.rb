# Success page (challenges#show once the quiz is completed).
# The score is computed by Ruby (Challenge#score): these helpers only pick what to show.
module SuccessHelper
  def success_title(score)
    if score >= 4
      "GREAT JOB!"
    elsif score >= 2
      "NICE TRY!"
    else
      "KEEP GOING!"
    end
  end

  # Happy Tama when at least half of the answers are right.
  def success_tama_image(score)
    if score >= 3
      "tamagotchi/tamagotchi_baby_happy.svg"
    else
      "tamagotchi/tamagotchi_baby_normal.svg"
    end
  end
end
