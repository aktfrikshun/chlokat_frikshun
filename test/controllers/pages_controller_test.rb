require "test_helper"

class PagesControllerTest < ActionDispatch::IntegrationTest
  test "home renders the public archive shell" do
    get root_path

    assert_response :success
    assert_select "h1", "Search the Chloe Katastrophe reconstruction."
    assert_select "form.archive-search"
  end
end

class ArchiveSearchControllerTest < ActionDispatch::IntegrationTest
  def with_catalog(fixture)
    prior = PublicArchiveCatalog.method(:load)
    PublicArchiveCatalog.define_singleton_method(:load) { |_path| fixture }
    yield
  ensure
    PublicArchiveCatalog.define_singleton_method(:load, prior)
  end

  def catalog
    PublicArchiveCatalog.parse(JSON.generate({
      format: 1, entries: [
        {slug: "fixture-moon", title: "Synthetic moon <script>fixture</script>", kind: "release",
         published_on: "2026-01-01", summary: "A synthetic song", tags: ["music"], public_url: nil},
        {slug: "fixture-art", title: "Synthetic illustration", kind: "artifact",
         published_on: "2026-01-02", summary: "A fictional picture", tags: ["art"], public_url: nil}
      ]
    }))
  end

  test "search renders only matching approved projection and escapes text" do
    with_catalog(catalog) do
      get root_path, params: {q: "moon music"}
      assert_response :success
      assert_select ".archive-result", count: 1
      assert_select ".archive-result h3", "Synthetic moon <script>fixture</script>"
      assert_select ".archive-result script", count: 0
      assert_select ".archive-search input[value='moon music']"
    end
  end

  test "nonstring and oversized queries fail closed" do
    with_catalog(catalog) do
      get root_path, params: {q: ["moon"]}
      assert_response :bad_request
      assert_select ".archive-result", count: 0
      get root_path, params: {q: "x" * 121}
      assert_response :bad_request
      assert_select ".archive-result", count: 0
    end
  end

  test "missing approved catalog is honestly unavailable" do
    with_catalog(PublicArchiveCatalog.new([], available: false)) do
      get root_path
      assert_response :success
      assert_select ".archive-results h2", "Archive catalog not yet available"
      assert_select ".archive-result", count: 0
    end
  end
end
