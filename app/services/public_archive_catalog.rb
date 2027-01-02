require "date"
require "json"
require "uri"

# The public archive searches only an independently approved projection.
# It does not query the private Creator DB or read private canon/media.
class PublicArchiveCatalog
  class Invalid < StandardError; end

  KINDS = %w[artifact fragment news release transmission].freeze
  HOSTS = %w[www.frikshun.com frikshun.com www.youtube.com youtube.com youtu.be open.spotify.com music.apple.com music.amazon.com].freeze
  MAX_BYTES = 2 * 1024 * 1024
  MAX_ENTRIES = 2_000
  MAX_RESULTS = 50
  MAX_QUERY = 120

  attr_reader :available

  def self.load(path)
    # Only the caller's fixed application path; no user-selected filename.
    return new([], available: false) unless path.file? && !path.symlink? && !path.dirname.symlink?
    bytes = File.open(path, File::RDONLY | File::NOFOLLOW) do |file|
      raise Invalid unless file.stat.file? && file.stat.size <= MAX_BYTES
      file.read(MAX_BYTES + 1)
    end
    parse(bytes)
  rescue Invalid, IOError, SystemCallError, JSON::ParserError, ArgumentError, EncodingError
    new([], available: false)
  end

  def self.parse(bytes)
    raise Invalid unless bytes.bytesize <= MAX_BYTES
    data = JSON.parse(bytes, allow_duplicate_key: false, max_nesting: 8)
    raise Invalid unless data.is_a?(Hash) && data.keys.sort == %w[entries format] && data["format"] == 1
    raise Invalid unless data["entries"].is_a?(Array) && data["entries"].size <= MAX_ENTRIES
    entries = data["entries"].map { |row| validate_row(row) }
    raise Invalid unless entries.map { |row| row.fetch("slug") }.uniq.size == entries.size
    new(entries, available: true)
  rescue JSON::ParserError, EncodingError
    raise Invalid
  end

  def self.text(value, max, empty: false)
    raise Invalid unless value.is_a?(String) && value.valid_encoding? && value.length <= max &&
      (empty || !value.strip.empty?) && !value.match?(/[[:cntrl:]]/) && value == value.strip
    value
  end

  def self.validate_row(row)
    raise Invalid unless row.is_a?(Hash) && row.keys.sort == %w[kind public_url published_on slug summary tags title]
    raise Invalid unless row["slug"].is_a?(String) && row["slug"].match?(/\A[a-z0-9][a-z0-9-]{0,79}\z/)
    raise Invalid unless KINDS.include?(row["kind"])
    text(row["title"], 160)
    text(row["summary"], 1000)
    raise Invalid unless row["published_on"].is_a?(String) && row["published_on"].match?(/\A\d{4}-\d{2}-\d{2}\z/)
    raise Invalid unless Date.iso8601(row["published_on"]).iso8601 == row["published_on"]
    raise Invalid unless row["tags"].is_a?(Array) && row["tags"].size <= 12
    row["tags"].each { |tag| text(tag, 60) }
    unless row["public_url"].nil?
      uri = URI.parse(text(row["public_url"], 1024))
      raise Invalid unless uri.scheme == "https" && HOSTS.include?(uri.host) && uri.port == 443 && !uri.userinfo
    end
    row
  rescue Date::Error, URI::InvalidURIError
    raise Invalid
  end

  def initialize(entries, available:)
    @available = available
    @entries = entries.sort_by { |row| [row.fetch("published_on"), row.fetch("slug")] }.reverse
  end

  def search(query)
    raise Invalid unless query.is_a?(String) && query.valid_encoding? && query.length <= MAX_QUERY && !query.match?(/[[:cntrl:]]/)
    terms = query.downcase.split
    @entries.select do |row|
      fields = [row.fetch("title"), row.fetch("summary"), row.fetch("kind"), row.fetch("published_on"), *row.fetch("tags")].join(" ").downcase
      terms.all? { |term| fields.include?(term) }
    end.first(MAX_RESULTS)
  end
end
