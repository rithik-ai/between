const app = require('./app');
const env = require('./config/env');
const { initSchema } = require('./config/database');

const startServer = async () => {
  try {
    await initSchema();
    app.listen(env.PORT, '0.0.0.0', () => {
      console.log(`===============================================`);
      console.log(`Between Us Backend Sanctuary Online`);
      console.log(`Port: ${env.PORT}`);
      console.log(`Health: http://localhost:${env.PORT}/api/health`);
      console.log(`===============================================`);
    });
  } catch (err) {
    console.error('Fatal initialization error:', err);
    process.exit(1);
  }
};

if (require.main === module) {
  startServer();
}

module.exports = { startServer };
