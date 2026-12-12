require("dotenv").config();
const express = require("express");
const os = require("os");
const path = require("path");

const app = express();

const PORT = process.env.PORT || 3000;

const APP_VERSION = process.env.APP_VERSION || "1.0.0";

const DEPLOYMENT_COLOR = process.env.DEPLOYMENT_COLOR || "BLUE";

const COMMIT_SHA = process.env.COMMIT_SHA || "local-development";

const DEPLOYED_AT = process.env.DEPLOYED_AT || new Date().toISOString();

// Middleware
app.use(express.json());

app.use((req, res, next) => {
  const start = Date.now();
  res.on("finish", () => {
    if (req.path !== "/health" || res.statusCode >= 400) {
      console.log(
        `[${new Date().toISOString()}] ${req.method} ${req.originalUrl} ${res.statusCode} ${Date.now() - start}ms`
      );
    }
  });
  next();
});

app.use(express.static(path.join(__dirname, "public")));

// Application information
app.get("/api/info", (req, res) => {
  res.json({
    application: "DeployVision",
    version: APP_VERSION,
    environment: DEPLOYMENT_COLOR,
    commit: COMMIT_SHA,
    deployedAt: DEPLOYED_AT,
    hostname: os.hostname(),
    status: "running",
  });
});

// Liveness check
app.get("/health", (req, res) => {
  if (process.env.APP_HEALTH_FAIL === "true") {
    return res.status(503).json({
      status: "unhealthy",
      message: "Simulated application failure",
    });
  }

  res.status(200).json({
    status: "healthy",
    application: "DeployVision",
    version: APP_VERSION,
    environment: DEPLOYMENT_COLOR,
  });
});

// Readiness check
app.get("/ready", (req, res) => {
  res.status(200).json({
    status: "ready",
    application: "DeployVision",
  });
});

// Root endpoint
app.get("/", (req, res) => {
  res.sendFile(path.join(__dirname, "public", "index.html"));
});

// 404 handler
app.use((req, res) => {
  res.status(404).json({
    error: "Route not found",
  });
});

// Export app for automated tests
module.exports = app;

// Start server only when executed directly
if (require.main === module) {
  app.listen(PORT, "0.0.0.0", () => {
    console.log(`DeployVision running on port ${PORT}`);

    console.log(`Version: ${APP_VERSION}`);

    console.log(`Environment: ${DEPLOYMENT_COLOR}`);
  });
}
