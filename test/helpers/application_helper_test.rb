require "test_helper"

class ApplicationHelperTest < ActionView::TestCase
  test "public archive paths are root relative by default" do
    with_mount(nil) do
      assert_equal "/", archive_public_path("/")
      assert_equal "/icon.png", archive_public_path("/icon.png")
      assert_equal "/icon.svg", archive_public_path("/icon.svg")
    end
  end

  test "reviewed archive search prefix scopes form and icons" do
    with_mount("/archive-search") do
      assert_equal "/archive-search/", archive_public_path("/")
      assert_equal "/archive-search/icon.png", archive_public_path("/icon.png")
      assert_equal "/archive-search/icon.svg", archive_public_path("/icon.svg")
      assert_raises(ArgumentError) { archive_public_path("/admin") }
    end
  end

  test "unreviewed mount fails closed" do
    with_mount("/unexpected") do
      assert_raises(ArgumentError) { archive_public_path("/") }
    end
  end

  private

  def with_mount(prefix)
    prior = Rails.application.config.relative_url_root
    Rails.application.config.relative_url_root = prefix
    yield
  ensure
    Rails.application.config.relative_url_root = prior
  end
end
