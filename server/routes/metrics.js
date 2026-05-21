// ==============================================
// Prometheus Metrics Endpoint
// ==============================================
// Exposes /metrics for Prometheus to scrape.
// Tracks: HTTP request duration, request count,
// active connections, and default Node.js metrics.
//
// Used by: k8s/servicemonitor.yaml, k8s/monitoring/
// ==============================================

import express from 'express';
import client from 'prom-client';

const router = express.Router();

// ---- Create a custom registry ----
const register = new client.Registry();

// ---- Collect default Node.js metrics (CPU, memory, event loop, GC) ----
client.collectDefaultMetrics({
    register,
    prefix: 'leathercad_',
    gcDurationBuckets: [0.001, 0.01, 0.1, 1, 2, 5],
});

// ---- Custom Metrics ----

// HTTP Request Duration Histogram
const httpRequestDuration = new client.Histogram({
    name: 'leathercad_http_request_duration_seconds',
    help: 'Duration of HTTP requests in seconds',
    labelNames: ['method', 'route', 'status_code'],
    buckets: [0.01, 0.05, 0.1, 0.25, 0.5, 1, 2.5, 5, 10],
    registers: [register],
});

// HTTP Request Counter
const httpRequestsTotal = new client.Counter({
    name: 'leathercad_http_requests_total',
    help: 'Total number of HTTP requests',
    labelNames: ['method', 'route', 'status_code'],
    registers: [register],
});

// Active Connections Gauge
const activeConnections = new client.Gauge({
    name: 'leathercad_active_connections',
    help: 'Number of active connections',
    registers: [register],
});

// HTTP Request Size
const httpRequestSize = new client.Summary({
    name: 'leathercad_http_request_size_bytes',
    help: 'Size of HTTP requests in bytes',
    labelNames: ['method', 'route'],
    registers: [register],
});

// ---- Middleware to track metrics ----
export const metricsMiddleware = (req, res, next) => {
    // Skip metrics endpoint itself
    if (req.path === '/metrics') {
        return next();
    }

    activeConnections.inc();
    const start = process.hrtime.bigint();

    // Normalize route path to avoid high cardinality
    const route = req.route?.path || req.path.split('/').slice(0, 3).join('/') || 'unknown';

    res.on('finish', () => {
        const duration = Number(process.hrtime.bigint() - start) / 1e9;
        const labels = {
            method: req.method,
            route: route,
            status_code: res.statusCode,
        };

        httpRequestDuration.observe(labels, duration);
        httpRequestsTotal.inc(labels);
        activeConnections.dec();

        if (req.headers['content-length']) {
            httpRequestSize.observe(
                { method: req.method, route: route },
                parseInt(req.headers['content-length'], 10)
            );
        }
    });

    next();
};

// ---- Metrics endpoint ----
router.get('/', async (req, res) => {
    try {
        res.set('Content-Type', register.contentType);
        res.end(await register.metrics());
    } catch (err) {
        res.status(500).end(err.message);
    }
});

export default router;
