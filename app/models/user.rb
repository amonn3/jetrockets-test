class User < ApplicationRecord
  has_many :posts, dependent: :destroy
  has_many :ratings, dependent: :destroy

  before_validation :normalize_login

  validates :login, presence: true, uniqueness: { case_sensitive: false }, length: { maximum: 100 }

  private

  def normalize_login
    self.login = login.to_s.strip.downcase
  end
end
