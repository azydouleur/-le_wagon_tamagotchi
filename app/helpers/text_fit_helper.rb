# Smaller font for long quiz texts, so a question and its 4 answers fit on a phone.
# Ruby only picks a CSS modifier from the text length (sizes in pages/_challenges.scss).
#
#   <h1 class="<%= question_title_class(question.content) %>">
#   # => "qcm-card__title qcm-card__title--long"
module TextFitHelper
  # Thresholds chosen from the 180 questions of config/quiz_bank.yml:
  # 41 questions are over 70 characters, 14 over 100; 62 answers over 45, 18 over 60.
  QUESTION_LIMITS = { long: 70, xlong: 100 }.freeze
  ANSWER_LIMITS = { long: 45, xlong: 60 }.freeze

  def question_title_class(text)
    fit_text_class("qcm-card__title", text, **QUESTION_LIMITS)
  end

  def answer_text_class(text)
    fit_text_class("qcm-answer__text", text, **ANSWER_LIMITS)
  end

  private

  def fit_text_class(base, text, long:, xlong:)
    length = text.to_s.length
    return "#{base} #{base}--xlong" if length > xlong
    return "#{base} #{base}--long" if length > long

    base
  end
end
