# ---- Stage 1: build ----
FROM golang:1.25-alpine AS build
WORKDIR /src

# Copy dependency files first so Docker can cache the download step
COPY go.mod go.sum ./
RUN go mod download

# Copy the rest of the code and compile a static binary
COPY . .
RUN CGO_ENABLED=0 GOOS=linux go build -trimpath -ldflags="-s -w" -o /out/server .

# ---- Stage 2: run ----
# distroless = no shell, no package manager; includes CA certificates for Atlas (TLS)
FROM gcr.io/distroless/static-debian12:nonroot
COPY --from=build /out/server /server
EXPOSE 8080
USER 65532:65532
ENTRYPOINT ["/server"]