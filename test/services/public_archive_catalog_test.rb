require "minitest/autorun"
require "tempfile"
require "pathname"
require_relative "../../app/services/public_archive_catalog"

class PublicArchiveCatalogTest < Minitest::Test
  def row(slug: "synthetic-song", title: "Synthetic moon song", kind: "release", published_on: "2026-01-02")
    {"slug"=>slug,"title"=>title,"kind"=>kind,"published_on"=>published_on,"summary"=>"A fictional testing fragment","tags"=>["music", "signal"],"public_url"=>"https://www.frikshun.com/example"}
  end

  def input(*rows)
    JSON.generate({"format"=>1,"entries"=>rows})
  end

  def test_literal_multi_term_search_and_recency
    catalog = PublicArchiveCatalog.parse(input(row, row(slug: "another", title: "Synthetic artwork", kind: "artifact", published_on: "2026-02-01")))
    assert_equal ["synthetic-song"], catalog.search("MOON release").map { |r| r["slug"] }
    assert_equal ["another", "synthetic-song"], catalog.search("").map { |r| r["slug"] }
    assert_empty catalog.search(".* OR 1=1")
    assert_empty catalog.search("nonexistent")
    assert_empty catalog.search("<script>")
  end

  def test_private_and_invalid_records_rejected
    assert_raises(PublicArchiveCatalog::Invalid) { PublicArchiveCatalog.parse(input(row.merge("private_body"=>"fictional hidden"))) }
    assert_raises(PublicArchiveCatalog::Invalid) { PublicArchiveCatalog.parse(input(row.merge("public_url"=>"javascript:alert(1)"))) }
    assert_raises(PublicArchiveCatalog::Invalid) { PublicArchiveCatalog.parse(input(row.merge("public_url"=>"https://www.frikshun.com@private.example/"))) }
    assert_raises(PublicArchiveCatalog::Invalid) { PublicArchiveCatalog.parse(input(row.merge("public_url"=>"https://127.0.0.1/"))) }
    assert_raises(PublicArchiveCatalog::Invalid) { PublicArchiveCatalog.parse(input(row, row)) }
    assert_raises(PublicArchiveCatalog::Invalid) { PublicArchiveCatalog.parse('{"format":1,"format":1,"entries":[]}') }
    assert_raises(PublicArchiveCatalog::Invalid) { PublicArchiveCatalog.parse(input(row.merge("published_on"=>"2026-02-30"))) }
  end

  def test_query_bounds
    c = PublicArchiveCatalog.parse(input(row))
    assert_raises(PublicArchiveCatalog::Invalid) { c.search(["synthetic"]) }
    assert_raises(PublicArchiveCatalog::Invalid) { c.search("x" * 121) }
    assert_raises(PublicArchiveCatalog::Invalid) { c.search("x\ny") }
  end

  def test_missing_or_invalid_catalog_unavailable
    Dir.mktmpdir do |dir|
      p = Pathname.new(dir).join("catalog.json")
      refute PublicArchiveCatalog.load(p).available
      p.write(input(row))
      assert PublicArchiveCatalog.load(p).available
      p.write(input(row.merge("private_body"=>"fictional hidden")))
      refute PublicArchiveCatalog.load(p).available
      p.unlink
      p.make_symlink("/dev/null")
      refute PublicArchiveCatalog.load(p).available
    end
  end
end
