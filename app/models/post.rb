require "ipaddr"

class Post < ApplicationRecord
  belongs_to :user
  has_many :ratings, dependent: :destroy

  validates :title, presence: true
  validates :body, presence: true
  validates :ip, presence: true
  validate :ip_format

  def average_rating
    return 0.0 if ratings_count.to_i.zero?

    (ratings_sum.to_f / ratings_count).round(4)
  end

  private

  def ip_format
    IPAddr.new(ip.to_s)
  rescue IPAddr::InvalidAddressError
    errors.add(:ip, "is invalid")
  end
end
