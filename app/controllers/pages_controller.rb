class PagesController < ApplicationController
  def home
    @catalog = PublicArchiveCatalog.load(Rails.root.join("public_catalog", "catalog.json"))
    @query = params.fetch(:q, "")
    @results = @catalog.search(@query)
  rescue PublicArchiveCatalog::Invalid
    @query = ""
    @results = []
    @query_invalid = true
    render :home, status: :bad_request
  end
end
