class ApplicationRecord < ActiveRecord::Base
  primary_abstract_class

  # Named colours; the values live in app/assets/stylesheets/_tokens.scss
  COLORS = %w[rose orange yellow green teal blue violet].freeze
end
