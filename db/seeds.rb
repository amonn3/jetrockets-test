require "securerandom"
require "faker"

users_count = (ENV["SEED_USERS"] || 100).to_i
posts_count = (ENV["SEED_POSTS"] || 200_000).to_i
ips_count   = (ENV["SEED_IPS"] || 50).to_i
rate_ratio  = (ENV["SEED_RATE_RATIO"] || "0.75").to_f
threads     = (ENV["SEED_THREADS"] || 8).to_i

# LOWER VALUES FOR FASTER TESTING
# users_count = (ENV["SEED_USERS"] || 20).to_i
# posts_count = (ENV["SEED_POSTS"] || 1000).to_i
# ips_count   = (ENV["SEED_IPS"] || 20).to_i
# rate_ratio  = (ENV["SEED_RATE_RATIO"] || "0.75").to_f
# threads     = (ENV["SEED_THREADS"] || 4).to_i

Faker::Config.random = Random.new(42)

def new_session
  s = ActionDispatch::Integration::Session.new(Rails.application)
  s.host! "localhost"
  s
end

def post_json(session, path, payload)
  session.post(path, params: payload.to_json, headers: { "CONTENT_TYPE" => "application/json", "ACCEPT" => "application/json" })
  raise "HTTP #{session.response.status} -> #{session.response.body}" unless session.response.successful? || session.response.redirect? || session.response.status == 201

  JSON.parse(session.response.body) rescue {}
end

logins = Array.new(users_count) { Faker::Internet.unique.username(separators: %w[_ -], specifier: 4..12).downcase }
ips = Array.new(ips_count) { Faker::Internet.ip_v4_address }
users = {}
puts "Creating initial posts to materialize users (#{logins.size})..."

s = new_session
logins.each_with_index do |login, i|
  resp = post_json(s, "/api/v1/posts", {
    title: "Hello from #{login}",
    body: Faker::Lorem.paragraph_by_chars(number: 160),
    ip: ips.sample,
    user_login: login
  })
  users[login] = resp.dig("user", "id")
  puts "  users materialized: #{i + 1}/#{logins.size}" if ((i + 1) % 20).zero?
end

user_ids = users.values
raise "No users created" if user_ids.empty?

remaining = posts_count - logins.size
batch = (remaining / threads.to_f).ceil

puts "Creating #{remaining} more posts across #{threads} threads (batch ~#{batch})..."
mutex = Mutex.new
created = 0

workers = threads.times.map do |tidx|
  Thread.new do
    s = new_session
    start_id = tidx * batch
    count = [ batch, remaining - start_id ].min
    count = 0 if count.negative?

    count.times do
      login = logins.sample
      payload = {
        title: Faker::Lorem.sentence(word_count: 3),
        body:  Faker::Lorem.paragraph_by_chars(number: 240),
        ip:    ips.sample,
        user_login: login
      }

      resp = post_json(s, "/api/v1/posts", payload)

      if rand < rate_ratio
        post_id = resp["id"]
        uid = user_ids.sample
        val = rand(1..5)
        s.post("/api/v1/ratings", params: { post_id: post_id, user_id: uid, value: val })
      end

      mutex.synchronize do
        created += 1
        puts "  posts: #{created}/#{remaining}" if (created % 2000).zero?
      end
    end
  end
end

workers.each(&:join)

puts "Done. Totals:"
puts "  Users: #{User.count}"
puts "  Posts: #{Post.count} (rated: #{Post.where('ratings_count > 0').count})"
puts "  Ratings: #{Rating.count}"
# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end
