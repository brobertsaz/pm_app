# Everything the app needs except its database. ./install or `docker compose up` runs both.
FROM node:24-slim AS assets
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
COPY esbuild.config.mjs ./
COPY app/javascript app/javascript
COPY app/assets app/assets
RUN npm run build && npm run build:css

FROM ruby:4.0.10-slim AS base
WORKDIR /app
ENV RAILS_ENV=production BUNDLE_WITHOUT=development:test BUNDLE_DEPLOYMENT=1 BUNDLE_PATH=/gems \
    RAILS_SERVE_STATIC_FILES=1 RAILS_LOG_TO_STDOUT=1 SELF_HOSTED=1

FROM base AS build
RUN apt-get update -qq && apt-get install -y --no-install-recommends build-essential git libpq-dev libyaml-dev pkg-config
COPY Gemfile Gemfile.lock ./
RUN bundle install && rm -rf /gems/ruby/*/cache
COPY . .
COPY --from=assets /app/app/assets/builds app/assets/builds
RUN SECRET_KEY_BASE_DUMMY=1 SKIP_JS_BUILD=1 SKIP_CSS_BUILD=1 bin/rails assets:precompile

FROM base
RUN apt-get update -qq && apt-get install -y --no-install-recommends libpq5 && rm -rf /var/lib/apt/lists/* && useradd --create-home app
COPY --from=build /gems /gems
COPY --from=build --chown=app:app /app /app
RUN mkdir -p storage tmp log && chown app:app storage tmp log
USER app
EXPOSE 3000
ENTRYPOINT ["bin/docker-start"]
CMD ["bin/rails", "server", "-b", "0.0.0.0"]
