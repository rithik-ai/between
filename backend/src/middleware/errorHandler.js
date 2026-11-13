const errorHandler = (err, req, res, next) => {
  console.error('API Error:', err.message || err);

  if (err.name === 'MulterError') {
    return res.status(400).json({ error: `Upload error: ${err.message}` });
  }

  const statusCode = err.statusCode || 500;
  const message = err.message || 'An unexpected error occurred within the sanctuary.';

  res.status(statusCode).json({
    error: message,
    details: process.env.NODE_ENV === 'development' ? err.stack : undefined,
  });
};

module.exports = errorHandler;
