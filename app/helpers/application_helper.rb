module ApplicationHelper
  # Only the reviewed public archive mount is supported; no request/user-derived path.
  def archive_public_path(path)
    raise ArgumentError, "Unapproved archive path" unless %w[/ /icon.png /icon.svg].include?(path)

    prefix = Rails.application.config.relative_url_root.to_s
    raise ArgumentError, "Unapproved archive mount" unless ["", "/archive-search"].include?(prefix)

    "#{prefix}#{path}"
  end
end
