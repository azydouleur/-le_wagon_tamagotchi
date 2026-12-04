require "test_helper"

class TextFitHelperTest < ActionView::TestCase
  test "short questions keep the normal size" do
    assert_equal "qcm-card__title", question_title_class("What does puts do?")
  end

  test "long questions get a smaller size" do
    assert_equal "qcm-card__title qcm-card__title--long", question_title_class("a" * 71)
    assert_equal "qcm-card__title qcm-card__title--xlong", question_title_class("a" * 101)
  end

  test "long answers get a smaller size" do
    assert_equal "qcm-answer__text", answer_text_class("map")
    assert_equal "qcm-answer__text qcm-answer__text--long", answer_text_class("a" * 46)
    assert_equal "qcm-answer__text qcm-answer__text--xlong", answer_text_class("a" * 61)
  end

  test "handles a blank text" do
    assert_equal "qcm-card__title", question_title_class(nil)
  end
end
