const fs = require('node:fs');
const path = require('node:path');

const source = path.dirname(require.resolve('swagger-ui-dist'));
const destination = path.resolve(__dirname, '../src/docs/swagger-ui');
const assets = [
  'swagger-ui.css',
  'swagger-ui-bundle.js',
  'swagger-ui-standalone-preset.js',
  'favicon-32x32.png',
  'favicon-16x16.png',
  'oauth2-redirect.html',
  'LICENSE',
  'NOTICE',
  'swagger-ui-bundle.js.LICENSE.txt',
  'swagger-ui-standalone-preset.js.LICENSE.txt',
];

fs.mkdirSync(destination, { recursive: true });

for (const asset of assets) {
  fs.copyFileSync(path.join(source, asset), path.join(destination, asset));
}
