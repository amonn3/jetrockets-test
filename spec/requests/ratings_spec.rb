require "rails_helper"

RSpec.describe "Ratings API", type: :request do
  let!(:user) { User.create!(login: "bob") }
  let!(:post_rec) { User.create!(login: "alice").posts.create!(title: "T", body: "B", ip: "2.2.2.2") }

  it "rates a post and returns average" do
    post "/api/v1/ratings", params: { post_id: post_rec.id, user_id: user.id, value: 5 }
    expect(response).to have_http_status(:created)
    expect(json["average_rating"]).to eq(5.0)
  end

  it "prevents double rating by same user" do
    post "/api/v1/ratings", params: { post_id: post_rec.id, user_id: user.id, value: 3 }
    post "/api/v1/ratings", params: { post_id: post_rec.id, user_id: user.id, value: 4 }
    expect(response.status).to eq(422)
    expect(json["errors"]).to be_present
  end

  it "handles concurrent ratings correctly" do
    users = 5.times.map { |i| User.create!(login: "u#{i}") }
    threads = users.map do |u|
      Thread.new { post "/api/v1/ratings", params: { post_id: post_rec.id, user_id: u.id, value: 5 } }
    end
    threads.each(&:join)

    post_rec.reload
    expect(post_rec.ratings_count).to eq(5)
    expect(post_rec.average_rating).to eq(5.0)
  end
end
