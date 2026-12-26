class Comment < ApplicationRecord
  belongs_to :comment_thread
  belongs_to :account

  validates :body, presence: true, length: { maximum: 10_000 }

  def author_name
    account.profile&.name.presence || account.email.split("@").first
  end
end
