require "test_helper"

class NavbarTest < ActionDispatch::IntegrationTest
  test "the welcome page has no navbar" do
    get root_url

    assert_select ".app-navbar", count: 0
    assert_select ".home a[href=?]", new_user_session_path, "LOG IN"
    assert_select ".home a[href=?]", new_user_registration_path, "Sign up"
  end

  test "the log in and sign up pages have no navbar" do
    get new_user_session_url
    assert_select ".app-navbar", count: 0
    assert_select ".auth a[href=?]", new_user_registration_path

    get new_user_registration_url
    assert_select ".app-navbar", count: 0
    assert_select ".auth a[href=?]", new_user_session_path
  end

  test "visitors can log in from the menu" do
    get new_user_password_url

    assert_select ".app-navbar__name", "TamagotMe"
    assert_select ".app-navbar .dropdown-item[href=?]", root_path, "Home"
    assert_select ".app-navbar .dropdown-item[href=?]", new_user_session_path, "Log in"
  end

  test "players see their pet name and can log out" do
    sign_in User.create!(email: "navbar@example.com", password: "password123", tama_name: "Pixel")
    get root_url

    assert_select ".app-navbar__name", "Pixel"
    assert_select ".app-navbar .dropdown-item[href=?]", destroy_user_session_path, "Log out"
  end
end
