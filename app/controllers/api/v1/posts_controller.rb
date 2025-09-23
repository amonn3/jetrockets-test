module Api
  module V1
    class PostsController < ApplicationController
      def create
        title = params.require(:title)
        body  = params.require(:body)
        ip    = params.require(:ip)
        login = params.require(:user_login).to_s.strip.downcase

        post = nil

        ActiveRecord::Base.transaction do
          user = User.find_or_create_by!(login: login)
          post = user.posts.build(title: title, body: body, ip: ip)
          post.save!
        end

        render json: serialize_post(post), status: :created
      rescue ActionController::ParameterMissing => e
        render json: { errors: { base: [e.message] } }, status: :unprocessable_entity
      rescue ActiveRecord::RecordInvalid => e
        render json: { errors: e.record.errors }, status: :unprocessable_entity
      end

      def top
        n = (params[:n] || params[:limit] || 10).to_i
        n = 1 if n < 1
        n = 1000 if n > 1000

        order_sql = "COALESCE(ratings_sum::float / NULLIF(ratings_count, 0), 0) DESC, id ASC"
        posts = Post.select(:id, :title, :body, :ratings_count, :ratings_sum)
          .order(Arel.sql(order_sql))
          .limit(n)

        render json: posts.as_json(only: %i[id title body])
      end

      private

      def serialize_post(post)
        {
          id: post.id,
          title: post.title,
          body: post.body,
          ip: post.ip.to_s,
          user: { id: post.user.id, login: post.user.login },
          ratings_count: post.ratings_count,
          average_rating: post.average_rating
        }
      end
    end
  end
end
