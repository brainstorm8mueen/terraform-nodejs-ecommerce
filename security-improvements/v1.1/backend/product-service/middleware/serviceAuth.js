const crypto = require('crypto');

const serviceAuth = (req, res, next) => {
  const expectedToken = process.env.SERVICE_TOKEN;

  // Fail closed if the service credential is missing
  if (!expectedToken || !/^[a-f0-9]{64}$/i.test(expectedToken)) {
    console.error('SERVICE_TOKEN is not configured correctly');

    return res.status(503).json({
      message: 'Inventory service unavailable'
    });
  }

  const providedToken = req.get('X-Service-Token');

  if (!providedToken || !/^[a-f0-9]{64}$/i.test(providedToken)) {
    return res.status(401).json({
      message: 'Service authentication required'
    });
  }

  const expected = Buffer.from(expectedToken, 'hex');
  const provided = Buffer.from(providedToken, 'hex');

  if (!crypto.timingSafeEqual(expected, provided)) {
    return res.status(403).json({
      message: 'Service access denied'
    });
  }

  next();
};

module.exports = serviceAuth;