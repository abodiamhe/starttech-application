package config

import "testing"

func TestLoadConfigFromEnvironment(t *testing.T) {
	t.Setenv("MONGO_URI", "mongodb://example")
	t.Setenv("REDIS_HOST", "my-redis.example.com")

	// An empty temp folder means there is no .env file, like inside a container.
	cfg, err := LoadConfig(t.TempDir())
	if err != nil {
		t.Fatalf("LoadConfig returned an error: %v", err)
	}

	if cfg.MongoURI != "mongodb://example" {
		t.Errorf("MongoURI = %q, want %q", cfg.MongoURI, "mongodb://example")
	}
	if cfg.RedisAddr != "my-redis.example.com:6379" {
		t.Errorf("RedisAddr = %q, want %q", cfg.RedisAddr, "my-redis.example.com:6379")
	}
}
