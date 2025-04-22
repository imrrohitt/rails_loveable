class Project < ApplicationRecord
  before_create :generate_slug
    def generate_slug
      self.slug = SecureRandom.alphanumeric(6).downcase
    end
end
  