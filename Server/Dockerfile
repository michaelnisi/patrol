# ================================
# Build image
# ================================
FROM swift:6.2-noble AS build

RUN export DEBIAN_FRONTEND=noninteractive DEBCONF_NONINTERACTIVE_SEEN=true \
    && apt-get -q update \
    && apt-get -q dist-upgrade -y \
    && apt-get install -y libjemalloc-dev \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /build

# The Server depends on ../Core by path, so the build context is the repository root.
COPY Core Core
COPY Server/Package.* Server/

WORKDIR /build/Server
RUN swift package resolve

COPY Server /build/Server

RUN swift build -c release \
    --product Server \
    --static-swift-stdlib \
    -Xlinker -ljemalloc

WORKDIR /staging

RUN cp "$(swift build --package-path /build/Server -c release --show-bin-path)/Server" ./

RUN cp "/usr/libexec/swift/linux/swift-backtrace-static" ./

RUN find -L "$(swift build --package-path /build/Server -c release --show-bin-path)/" -regex '.*\.resources$' -exec cp -Ra {} ./ \;

# ================================
# Run image
# ================================
FROM ubuntu:noble

# FoundationNetworking (URLSession) needs libcurl4.
RUN export DEBIAN_FRONTEND=noninteractive DEBCONF_NONINTERACTIVE_SEEN=true \
    && apt-get -q update \
    && apt-get -q dist-upgrade -y \
    && apt-get -q install -y \
      libjemalloc2 \
      ca-certificates \
      tzdata \
      libcurl4 \
    && rm -r /var/lib/apt/lists/*

RUN useradd --user-group --create-home --system --skel /dev/null --home-dir /app server

WORKDIR /app

COPY --from=build --chown=server:server /staging /app

ENV SWIFT_BACKTRACE=enable=yes,sanitize=yes,threads=all,images=all,interactive=no,swift-backtrace=./swift-backtrace-static

ENV HOST=0.0.0.0
ENV PORT=8080

USER server:server

EXPOSE 8080

ENTRYPOINT ["./Server"]
