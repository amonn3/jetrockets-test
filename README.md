## JetRockets Test API

A small Ruby on Rails (API‑only) application to create posts, rate them, list top posts by average rating, and find IP addresses used by multiple authors.

### Stack and tools
- **Ruby**: 3.3.1
- **Rails**: 7.2 (API‑only)
- **Database**: PostgreSQL 16
- **Tests**: RSpec
- **Quality**: RuboCop
- **Seeding**: Faker, `ActionDispatch::Integration::Session` (seed data is created by calling the API itself)

### Requirements
- Docker Desktop (or a local PostgreSQL instance)
- Ruby 3.3.1 and Bundler

### Database (Docker)
Run a PostgreSQL container:
```bash
docker run --name jetrockets-pg -d -e POSTGRES_USER=postgres -e POSTGRES_PASSWORD=postgres -e POSTGRES_DB=jetrockets_dev -p 5432:5432 postgres:16
# If 5432 is busy, map another host port, e.g.: -p 5433:5432
```

Set a single `DATABASE_URL` to be used by both development and test (optional for development; `config/database.yml` already provides a local fallback):

```bash
bundle install

export DATABASE_URL=postgres://postgres:postgres@localhost:5432/jetrockets_dev && bin/rails runner 'puts ENV["DATABASE_URL"]' && bin/rails db:prepare && RAILS_ENV=test bin/rails db:prepare

```

### Project setup
```bash
gem install bundler --conservative
bundle install
```

### Run the server
```bash
bin/rails s
```
App will be available at `http://localhost:3000`.

### Seeding (populate data)
The seed script performs HTTP requests against the API. Defaults match the task requirements (~100 users, ~200k posts, ~50 IPs, ~75% rated). For quick testing you can reduce the volumes via environment variables.

Available environment variables (defaults in parentheses):
- `SEED_USERS` (100): number of unique users
- `SEED_POSTS` (200000): total posts to create
- `SEED_IPS` (50): number of random IPv4 addresses
- `SEED_RATE_RATIO` (0.75): probability that a new post receives a rating
- `SEED_THREADS` (8): threads used to parallelize generation

Run:
```bash
bin/rails db:seed
# or with custom volumes
SEED_USERS=50 SEED_POSTS=5000 SEED_IPS=50 SEED_THREADS=6 bin/rails db:seed
```

### Endpoints
Base URL: `http://localhost:3000`

- `GET /up` — health check

- `POST /api/v1/posts` — create a post (creates the user if missing)
  - JSON body:
  ```json
  { "title": "Post Title", "body": "Post Content", "ip": "1.2.3.4", "user_login": "alice" }
  ```
  - 201 Response:
  ```json
  { "id": 1, "title": "Second Post", "body": "Post content", "ip": "1.2.3.4", "user": { "id": 1, "login": "alice" }, "ratings_count": 0, "average_rating": 0.0 }
  ```

- `GET /api/v1/posts/top?n=10` — top N posts by average rating
  - Query: `n` or `limit` (1..1000)
  - 200 Response: list of `{ id, title, body }`

- `POST /api/v1/ratings` — rate a post
  - JSON body:
  ```json
  { "post_id": 1, "user_id": 2, "value": 5 }
  ```
  - 201 Response:
  ```json
  { "average_rating": 5.0 }
  ```
  - 422 Errors:
    - Duplicate rating: `{ "errors": { "base": ["already rated by this user"] }, "average_rating": 5.0 }`
    - Invalid value: `{ "errors": { "value": ["rating must be between 1 and 5"] }, "average_rating": 0.0 }`

- `GET /api/v1/ips/multi_author` — IPs used by more than one author
  - 200 Response: `[{ "ip": "4.4.4.4", "authors": ["alice", "bob"] }]`

### Quick cURL examples
```bash
# Create post
curl -X POST "http://localhost:3000/api/v1/posts" \
  -H "Content-Type: application/json" \
  -d '{"title":"Hello","body":"World","ip":"1.2.3.4","user_login":"alice"}'

# Top 10 posts
curl "http://localhost:3000/api/v1/posts/top?n=10"

# Rate post
curl -X POST "http://localhost:3000/api/v1/ratings" \
  -H "Content-Type: application/json" \
  -d '{"post_id":1,"user_id":2,"value":5}'

# IPs with multiple authors
curl "http://localhost:3000/api/v1/ips/multi_author"
```

### Tests and quality
```bash
bin/rspec          # tests
bin/rubocop        # lint
```

### Troubleshooting
- Blocked hosts while seeding: the seed script forces `localhost` for requests. If you see this at runtime, add the host to `config/environments/development.rb` (`config.hosts << "localhost"`).
- "connection to server on socket ... failed": ensure PostgreSQL is running (Docker) and that the server process has the correct `DATABASE_URL` in its environment (`bin/rails runner 'puts ENV["DATABASE_URL"]'`).
- Port already in use when starting Postgres: map another port, e.g. `-p 5433:5432` and adjust the URL accordingly.

### Implementation notes
- `RatingsController` wraps rating creation in a transaction and uses `Post.lock` to update counters safely.
- `ratings` table has a unique index on `(post_id, user_id)` and a database `CHECK` constraint `value BETWEEN 1 AND 5`.
- `Post` stores `ratings_count` and `ratings_sum` to compute the average efficiently.
- Rails frameworks loaded: `action_controller`, `active_record`. Unused frameworks (mailers, storage, view, cable, text, mailbox, job) are disabled for a lean API-only setup.

### Useful scripts
- `bin/setup` — install dependencies, prepare the database and restart the app.
