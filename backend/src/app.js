const express = require('express');
const cors = require('cors');
const morgan = require('morgan');
const path = require('path');
const env = require('./config/env');
const errorHandler = require('./middleware/errorHandler');

const authRoutes = require('./routes/authRoutes');
const memoriesRoutes = require('./routes/memoriesRoutes');
const journalRoutes = require('./routes/journalRoutes');
const companionsRoutes = require('./routes/companionsRoutes');
const notificationsRoutes = require('./routes/notificationsRoutes');
const usersRoutes = require('./routes/usersRoutes');
const postsRoutes = require('./routes/postsRoutes');
const storiesRoutes = require('./routes/storiesRoutes');

const app = express();

// Middleware
const allowedOrigins = process.env.ALLOWED_ORIGINS
  ? process.env.ALLOWED_ORIGINS.split(',').map((s) => s.trim())
  : '*';

app.use(
  cors({
    origin: (origin, callback) => {
      // Mobile apps and non-browser curl/Postman requests don't send an Origin header
      if (!origin || allowedOrigins === '*' || allowedOrigins.includes(origin)) {
        return callback(null, true);
      }
      return callback(new Error(`Origin ${origin} not permitted by CORS policy`));
    },
    methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
    allowedHeaders: ['Content-Type', 'Authorization'],
  })
);
app.use(express.json());
app.use(express.urlencoded({ extended: true }));
if (process.env.NODE_ENV !== 'test') {
  app.use(morgan('dev'));
}

// Static Media Serving
app.use('/uploads', (req, res, next) => {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Cross-Origin-Resource-Policy', 'cross-origin');
  next();
}, express.static(env.UPLOAD_DIR));

// Root endpoint for browser navigation
app.get('/', (req, res) => {
  res.status(200).json({
    status: 'online',
    product: 'Between Us Backend Sanctuary',
    tagline: 'A quiet place for loud thoughts.',
    health: '/api/health',
    timestamp: new Date().toISOString(),
  });
});

// Health check endpoint
app.get('/api/health', (req, res) => {
  res.status(200).json({
    status: 'online',
    product: 'Between Us',
    tagline: 'A quiet place for loud thoughts.',
    timestamp: new Date().toISOString(),
  });
});

// API Routes
app.use('/api/auth', authRoutes);
app.use('/api/memories', memoriesRoutes);
app.use('/api/journal', journalRoutes);
app.use('/api/companions', companionsRoutes);
app.use('/api/notifications', notificationsRoutes);
app.use('/api/users', usersRoutes);
app.use('/api/posts', postsRoutes);
app.use('/api/stories', storiesRoutes);

// Error Handling Middleware
app.use(errorHandler);

module.exports = app;
