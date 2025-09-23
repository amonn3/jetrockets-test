require "rails_helper"

RSpec.describe "Posts API", type: :request do
  it "creates a post and a user if missing" do
    post "/api/v1/posts", params: {
      title: "Title",
      body: "Body",
      ip: "1.2.3.4",
      user_login: "Alice"
    }.to_json, headers: { "CONTENT_TYPE" => "application/json" }

    expect(response).to have_http_status(:created)
    expect(json["id"]).to be_present
    expect(json["user"]["login"]).to eq("alice")
  end

  it "returns validation errors" do
    post "/api/v1/posts", params: { title: "", body: "", ip: "", user_login: "" }.to_json,
         headers: { "CONTENT_TYPE" => "application/json" }

    expect(response.status).to eq(422)
    expect(json["errors"]).to be_present
  end
end
