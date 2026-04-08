ARG ELIXIR_VERSION=1.17.3
ARG OTP_VERSION=27.0
ARG DEBIAN_VERSION=bookworm-20260316-slim
ARG BUILDER_IMAGE="hexpm/elixir:${ELIXIR_VERSION}-erlang-${OTP_VERSION}-debian-${DEBIAN_VERSION}"
ARG RUNNER_IMAGE="debian:bookworm-slim"

FROM ${BUILDER_IMAGE} AS builder

RUN apt-get update -y && \
  apt-get install -y build-essential git curl ca-certificates nodejs npm && \
  apt-get clean && rm -rf /var/lib/apt/lists/*

WORKDIR /app

RUN mix local.hex --force && mix local.rebar --force

ENV MIX_ENV=prod

COPY mix.exs ./
COPY mix.lock ./
COPY config ./config
RUN mix deps.get --only ${MIX_ENV}
RUN mix deps.compile

COPY assets/package.json assets/package-lock.json ./assets/
COPY assets/vendor/live_svelte ./assets/vendor/live_svelte
RUN cd assets && npm ci

COPY priv ./priv
COPY lib ./lib
COPY assets ./assets

RUN mix assets.deploy
RUN mix compile
RUN mix release

FROM ${RUNNER_IMAGE} AS runner

RUN apt-get update -y && \
  apt-get install -y libstdc++6 openssl libncurses6 locales ca-certificates curl nodejs && \
  apt-get clean && rm -rf /var/lib/apt/lists/*

ENV LANG=C.UTF-8
ENV MIX_ENV=prod
ENV PHX_SERVER=true
ENV NODE_ENV=production

WORKDIR /app

COPY --from=builder /app/_build/prod/rel/autopublish_ai ./

CMD ["/app/bin/autopublish_ai", "start"]
