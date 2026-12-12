const test = require("node:test");
const assert = require("node:assert/strict");

const app = require("../server");

const server = app.listen(0);

const baseUrl = () => `http://127.0.0.1:${server.address().port}`;

test("Application should return HTTP 200", async () => {
  const response = await fetch(baseUrl());

  assert.equal(response.status, 200);
});

test("Application information should be available", async () => {
  const response = await fetch(`${baseUrl()}/api/info`);

  const data = await response.json();

  assert.equal(response.status, 200);
  assert.equal(data.application, "DeployVision");
  assert.equal(data.status, "running");
  assert.ok(data.version);
  assert.ok(data.environment);
  assert.ok(data.hostname);
});

test("Health endpoint should return healthy", async () => {
  const response = await fetch(`${baseUrl()}/health`);

  const data = await response.json();

  assert.equal(response.status, 200);
  assert.equal(data.status, "healthy");
});

test("Health endpoint should return 503 when APP_HEALTH_FAIL is true", async () => {
  const previous = process.env.APP_HEALTH_FAIL;
  process.env.APP_HEALTH_FAIL = "true";

  try {
    const response = await fetch(`${baseUrl()}/health`);
    const data = await response.json();

    assert.equal(response.status, 503);
    assert.equal(data.status, "unhealthy");
  } finally {
    if (previous === undefined) {
      delete process.env.APP_HEALTH_FAIL;
    } else {
      process.env.APP_HEALTH_FAIL = previous;
    }
  }
});

test("Readiness endpoint should return ready", async () => {
  const response = await fetch(`${baseUrl()}/ready`);

  const data = await response.json();

  assert.equal(response.status, 200);
  assert.equal(data.status, "ready");
});

test("Unknown routes should return 404", async () => {
  const response = await fetch(`${baseUrl()}/unknown`);

  assert.equal(response.status, 404);
});

test.after(() => {
  server.close();
});
