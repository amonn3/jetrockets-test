module Api
  module V1
    class IpsController < ApplicationController
      def index
        rows = Post.joins(:user)
          .group(:ip)
          .having("COUNT(DISTINCT users.id) > 1")
          .pluck(Arel.sql("ip::text"), Arel.sql("ARRAY_AGG(DISTINCT users.login)"))

        render json: rows.map { |ip, authors| { ip: ip, authors: authors } }
      end
    end
  end
end
