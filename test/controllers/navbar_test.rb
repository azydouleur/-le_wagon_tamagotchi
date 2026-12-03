require "test_helper"

class NavbarTest < ActionDispatch::IntegrationTest
  test "visitors can log in from the menu" do
    get root_url

    assert_select ".app-navbar__name", "TamagotMe"
    assert_select ".app-navbar .dropdown-item[href=?]", root_path, "Profile"
    assert_select ".app-navbar .dropdown-item[href=?]", new_user_session_path, "Log in"
  end

  test "players see their pet name and can log out" do
    sign_in User.create!(email: "navbar@example.com", password: "password123", tama_name: "Pixel")
    get root_url

    assert_select ".app-navbar__name", "Pixel"
    assert_select ".app-navbar .dropdown-item[href=?]", destroy_user_session_path, "Log out"
  end
end
