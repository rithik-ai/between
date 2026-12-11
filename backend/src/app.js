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

const fs = require('fs');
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

// Direct APK Download endpoint for Android devices
app.get(['/download/app.apk', '/download/apk', '/app.apk'], (req, res) => {
  const publicApk = path.join(__dirname, '../public/between-us.apk');
  const buildApk = path.join(__dirname, '../../build/app/outputs/flutter-apk/app-arm64-v8a-release.apk');
  const targetApk = fs.existsSync(publicApk) ? publicApk : (fs.existsSync(buildApk) ? buildApk : null);

  if (targetApk) {
    res.setHeader('Content-Type', 'application/vnd.android.package-archive');
    res.setHeader('Content-Disposition', 'attachment; filename="between-us.apk"');
    return res.sendFile(targetApk);
  }
  return res.status(404).json({ error: 'Android APK build not found.' });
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

// Flutter Web Application Static Serving & SPA Fallback for iPhone / Safari / Desktop
const webDir = path.join(__dirname, '../public');
if (fs.existsSync(webDir)) {
  app.use(express.static(webDir, {
    setHeaders: (res, filePath) => {
      if (
        filePath.endsWith('index.html') ||
        filePath.endsWith('flutter_bootstrap.js') ||
        filePath.endsWith('flutter_service_worker.js') ||
        filePath.endsWith('main.dart.js')
      ) {
        res.setHeader('Cache-Control', 'no-store, no-cache, must-revalidate, proxy-revalidate');
        res.setHeader('Pragma', 'no-cache');
        res.setHeader('Expires', '0');
      }
    },
  }));

  // SPA fallback for all web client routes (e.g. /welcome, /login, /home, /memories)
  app.get('*', (req, res, next) => {
    if (req.path.startsWith('/api') || req.path.startsWith('/uploads') || req.path.startsWith('/download')) {
      return next();
    }
    const indexPath = path.join(webDir, 'index.html');
    if (fs.existsSync(indexPath)) {
      res.setHeader('Cache-Control', 'no-store, no-cache, must-revalidate, proxy-revalidate');
      res.setHeader('Pragma', 'no-cache');
      res.setHeader('Expires', '0');
      return res.sendFile(indexPath);
    }
    return next();
  });
} else {
  // Root fallback if web app is not built yet
  app.get('/', (req, res) => {
    res.status(200).json({
      status: 'online',
      product: 'Between Us Backend Sanctuary',
      tagline: 'A quiet place for loud thoughts.',
      health: '/api/health',
      timestamp: new Date().toISOString(),
    });
  });
}

// Error Handling Middleware
app.use(errorHandler);

module.exports = app;
