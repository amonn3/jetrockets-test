require "rails_helper"

RSpec.describe "Top posts and IPs", type: :request do
  it "returns top N posts by average rating" do
    u = User.create!(login: "x")
    p1 = u.posts.create!(title: "A", body: "B", ip: "3.3.3.3")
    p2 = u.posts.create!(title: "C", body: "D", ip: "3.3.3.3")
    v = User.create!(login: "y")
    Rating.create!(post: p1, user: v, value: 3)
    p1.update!(ratings_count: 1, ratings_sum: 3)

    get "/api/v1/posts/top", params: { n: 1 }
    expect(response).to have_http_status(:ok)
    expect(json.first["id"]).to eq(p1.id)
  end

  it "returns IPs posted by several different authors" do
    a = User.create!(login: "a")
    b = User.create!(login: "b")
    a.posts.create!(title: "1", body: "1", ip: "4.4.4.4")
    b.posts.create!(title: "2", body: "2", ip: "4.4.4.4")

    get "/api/v1/ips/multi_author"
    expect(response).to have_http_status(:ok)
    row = json.find { |h| h["ip"] == "4.4.4.4" }
    expect(row).to be_present
    expect(row["authors"].sort).to eq(%w[a b])
  end
end
