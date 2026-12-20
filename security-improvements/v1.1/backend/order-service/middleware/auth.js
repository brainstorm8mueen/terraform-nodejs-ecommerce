const jwt = require('jsonwebtoken');

const auth = (req, res, next) => {
  const header = req.get('Authorization');

  if (!header || !/^Bearer \S+$/.test(header)) {
    return res.status(401).json({
      message: 'Authentication required'
    });
  }

  if (!process.env.JWT_SECRET || process.env.JWT_SECRET.length < 32) {
    console.error('JWT_SECRET configuration missing');
    return res.status(503).json({
      message: 'Authentication service unavailable'
    });
  }

  try {
    const decoded = jwt.verify(
      header.substring(7),
      process.env.JWT_SECRET,
      { algorithms: ['HS256'] }
    );

    if (
      typeof decoded.userId !== 'string' ||
      !/^[a-f0-9]{24}$/i.test(decoded.userId)
    ) {
      return res.status(401).json({
        message: 'Invalid token'
      });
    }

    req.user = decoded;
    next();

  } catch (error) {
    return res.status(401).json({
      message: 'Invalid or expired token'
    });
  }
};

module.exports = auth;