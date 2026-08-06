import compression from 'compression';
import cors from 'cors';
import 'dotenv/config';
import express from 'express';
import helmet from 'helmet';
import { resolve } from 'path';
import pkg from 'pg';
import { db } from './database/index.js';
import { errorHandler, notFoundHandler } from './middleware/errorHandler.js';
import todosRouter from './routes/todos.js';

const { Pool } = pkg;

const app = express();
const PORT = process.env.PORT || 8080;

// Configure PostgreSQL pool for Cloud SQL connection check
const pgPool = new Pool({
  host: process.env.DB_HOST || 'localhost',
  user: process.env.DB_USER || 'postgres',
  password: process.env.DB_PASSWORD || 'password',
  database: process.env.DB_NAME || 'workpay_db',
  port: parseInt(process.env.DB_PORT || '5432', 10),
  ssl: process.env.DB_SSL === 'true' ? { rejectUnauthorized: false } : false
});

// Security middleware
app.use(
  helmet({
    contentSecurityPolicy: false, // Disable CSP for development
  })
);

// CORS configuration
app.use(
  cors({
    origin:
      process.env.NODE_ENV === 'production'
        ? process.env.ALLOWED_ORIGINS?.split(',') || []
        : ['http://localhost:5173', 'http://localhost:3000'],
    credentials: true,
  })
);

// Compression middleware
app.use(compression());

// Body parsing middleware
app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({ extended: true }));

// General Health check endpoint
app.get('/health', (req, res) => {
  res.json({
    success: true,
    message: 'Server is healthy',
    timestamp: new Date().toISOString(),
  });
});

// Database Health check endpoint (Deliverable #5 requirement)
app.get('/health/db', async (req, res) => {
  try {
    const client = await pgPool.connect();
    const result = await client.query('SELECT NOW() as current_time, 1 as status;');
    client.release();
    res.status(200).json({
      status: 'healthy',
      database: 'connected',
      timestamp: result.rows[0].current_time
    });
  } catch (err: any) {
    console.error('Database connection error:', err);
    res.status(500).json({
      status: 'unhealthy',
      database: 'disconnected',
      error: err.message
    });
  }
});

// API routes
app.use('/api/todos', todosRouter);

// Serve static files in production
if (process.env.NODE_ENV === 'production') {
  const staticPath = resolve(process.cwd(), 'dist/client');
  app.use(express.static(staticPath));

  // Catch-all route for SPA
  app.use((req, res, next) => {
    if (req.method === 'GET' && !req.path.startsWith('/api/')) {
      res.sendFile(resolve(staticPath, 'index.html'));
    } else {
      next();
    }
  });
}

// Error handling middleware
app.use(notFoundHandler);
app.use(errorHandler);

// Graceful shutdown handler
const gracefulShutdown = async (signal: string) => {
  console.log(`Received ${signal}. Starting graceful shutdown...`);

  try {
    await db.teardown();
    await pgPool.end();
    console.log('Database connections closed.');
    process.exit(0);
  } catch (error) {
    console.error('Error during graceful shutdown:', error);
    process.exit(1);
  }
};

// Register graceful shutdown handlers
process.on('SIGINT', () => gracefulShutdown('SIGINT'));
process.on('SIGTERM', () => gracefulShutdown('SIGTERM'));
process.on('SIGUSR2', () => gracefulShutdown('SIGUSR2')); // Sent by nodemon

// Initialize database and start server
async function startServer() {
  try {
    await db.init();
    console.log('Database initialized successfully');

    const server = app.listen(PORT, () => {
      console.log(`Server is running on port ${PORT}`);
      console.log(`Environment: ${process.env.NODE_ENV || 'development'}`);

      if (process.env.NODE_ENV !== 'production') {
        console.log(`API available at: http://localhost:${PORT}/api`);
        console.log(`Health check: http://localhost:${PORT}/health`);
        console.log(`DB Health check: http://localhost:${PORT}/health/db`);
      }
    });

    // Handle server errors
    server.on('error', (error) => {
      console.error('Server error:', error);
      process.exit(1);
    });
  } catch (error) {
    console.error('Failed to start server:', error);
    process.exit(1);
  }
}

startServer();