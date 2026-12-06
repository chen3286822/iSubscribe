FROM golang:1.24-alpine AS builder

ARG GOPROXY=https://goproxy.cn|https://proxy.golang.org|direct
ENV GOPROXY=${GOPROXY}

WORKDIR /src
COPY go.mod go.sum* ./
RUN go mod download

COPY . .
RUN CGO_ENABLED=0 go build -tags timetzdata -ldflags="-s -w" -o /out/isubscribe-server ./cmd/server

FROM alpine:3.21

WORKDIR /app
COPY --from=builder /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/ca-certificates.crt
COPY --from=builder /out/isubscribe-server /usr/local/bin/isubscribe-server

ENV PORT=8080 \
    DB_PATH=/data/isubscribe.db \
    ALLOW_REGISTRATION=true \
    EXCHANGE_RATE_REFRESH_HOURS=12 \
    TZ=Asia/Shanghai

VOLUME ["/data"]
EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=5s --retries=3 \
  CMD wget -qO- http://127.0.0.1:${PORT}/api/v1/health || exit 1

ENTRYPOINT ["/usr/local/bin/isubscribe-server"]
