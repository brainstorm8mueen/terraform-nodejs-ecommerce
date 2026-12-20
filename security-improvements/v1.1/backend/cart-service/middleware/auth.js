const jwt = require('jsonwebtoken');

const auth = (req, res, next) => {
  const header = req.get('Authorization');

  if (!header || !/^Bearer \S+$/.test(header)) {
    return res.status(401).json({
      message: 'Authentication required'
    });
  }

  try {
    if (!process.env.JWT_SECRET || process.env.JWT_SECRET.length < 32) {
      throw new Error('JWT configuration missing');
    }

    const token = header.substring(7);

    const decoded = jwt.verify(token, process.env.JWT_SECRET, {
      algorithms: ['HS256']
    });

    if (!decoded.userId || !/^[a-f0-9]{24}$/i.test(decoded.userId)) {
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