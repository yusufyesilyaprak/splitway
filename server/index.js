// Sunucunun giriş noktası: ortam değişkenlerini yükler ve portu dinler.
require('dotenv').config({ quiet: true });
const app = require('./app');

const port = process.env.PORT || 3000;
app.listen(port, () => console.log(`Splitway sunucusu ${port} portunda çalışıyor`));
