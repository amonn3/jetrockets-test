module Api
  module V1
    class RatingsController < ApplicationController
      def create
        pp = rating_params
        post_id = pp[:post_id]
        user_id = pp[:user_id]
        value = pp[:value]

        avg = nil

        ActiveRecord::Base.transaction do
          post = Post.lock.find(post_id)
          rating = post.ratings.create!(user_id: user_id, value: value)
          post.update!(
            ratings_count: post.ratings_count + 1,
            ratings_sum: post.ratings_sum + rating.value
          )
          avg = post.average_rating
        end

        render json: { average_rating: avg }, status: :created
      rescue ActionController::ParameterMissing => e
        render json: { errors: { base: [e.message] } }, status: :unprocessable_entity
      rescue ActiveRecord::RecordInvalid => e
        post = Post.find_by(id: params[:post_id])
        avg = post&.average_rating || 0.0

        if e.record.errors[:value].present?
          render json: {
            errors: { value: ["rating must be between 1 and 5"] },
            average_rating: avg
          }, status: :unprocessable_entity
        else
          render json: { errors: { base: ["already rated by this user"] }, average_rating: avg }, status: :unprocessable_entity
        end
      rescue ActiveRecord::RecordNotUnique
        post = Post.find_by(id: params[:post_id])
        avg = post&.average_rating || 0.0
        render json: { errors: { base: ["already rated by this user"] }, average_rating: avg }, status: :unprocessable_entity
      end

      private

      def rating_params
        {
          post_id: params.require(:post_id),
          user_id: params.require(:user_id),
          value: params.require(:value).to_i
        }
      end
    end
  end
end
