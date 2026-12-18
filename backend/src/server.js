const app = require('./app');

const port = Number(process.env.PORT) || 3001;
const server = app.listen(port, () => {
  console.log(`Smart Hostel API listening on ${port}`);
});

async function shutdown() {
  server.close(async () => {
    try {
      await require('./db').$disconnect();
    } finally {
      process.exit(0);
    }
  });
}

process.on('SIGINT', shutdown);
process.on('SIGTERM', shutdown);
