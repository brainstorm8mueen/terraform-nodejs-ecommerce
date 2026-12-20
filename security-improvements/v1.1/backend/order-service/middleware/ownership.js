const ownership = (req, res, next) => {
  const authenticatedUserId =
    req.user?.userId?.toString().toLowerCase();

  const requestedUserId =
    req.params.userId?.toLowerCase();

  if (!authenticatedUserId || authenticatedUserId !== requestedUserId) {
    return res.status(403).json({
      message: 'Access denied'
    });
  }

  next();
};

module.exports = ownership;