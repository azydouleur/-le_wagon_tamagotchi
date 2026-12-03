require "test_helper"

class ChatsHelperTest < ActionView::TestCase
  test "renders code blocks, inline code and bold text" do
    html = chat_markdown("Use **map**:\n\n```ruby\n[1, 2].map { |n| n * 2 }\n```\n\nIt returns `[2, 4]`.")

    assert_includes html, "<strong>map</strong>"
    assert_includes html, "<pre><code>"
    assert_includes html, "[1, 2].map { |n| n * 2 }"
    assert_includes html, "<code>[2, 4]</code>"
  end

  test "escapes HTML written by the AI" do
    html = chat_markdown("Look: <script>alert('x')</script> <img src=x onerror=alert(1)>")

    assert_not_includes html, "<script"
    assert_not_includes html, "<img"
    assert_includes html, "&lt;script&gt;"
  end

  test "keeps HTML inside code blocks as text" do
    html = chat_markdown("```\n<div class=\"card\">Hi</div>\n```")

    assert_includes html, "&lt;div"
    assert_not_includes html, "<div"
  end

  test "never turns a javascript: link into a clickable link" do
    html = chat_markdown("[docs](https://guides.rubyonrails.org) and [trap](javascript:alert(1))")

    assert_includes html, %(<a href="https://guides.rubyonrails.org">docs</a>)
    # Redcarpet leaves the unsafe link as plain text (safe_links_only)
    assert_not_includes html, %(href="javascript)
  end

  test "removes tags outside the whitelist (headings, images, tables)" do
    html = chat_markdown("# Title\n\n![cat](https://example.com/cat.png)")

    assert_not_includes html, "<h1"
    assert_not_includes html, "<img"
    assert_includes html, "Title"
  end

  test "returns an empty string for blank content" do
    assert_equal "", chat_markdown(nil).to_s.strip
  end
end
