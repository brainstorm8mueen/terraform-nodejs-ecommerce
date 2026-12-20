const express = require('express');
const Product = require('../models/Product');
const serviceAuth = require('../middleware/serviceAuth');

const router = express.Router();
// Temporary fail-closed policy: admin identity verification is not implemented.
const denyAdmin = (req, res) => res.status(403).json({
  message: 'Administrative operation unavailable'
});

const mongoose = require('mongoose');

// @route   GET /api/products
// @desc    Get all products with filtering and pagination
// @access  Public
router.get('/', async (req, res) => {
  try {
    const {
      page = 1,
      limit = 10,
      category,
      minPrice,
      maxPrice,
      search,
      sortBy = 'createdAt',
      sortOrder = 'desc',
      featured
    } = req.query;

    // Build filter object
    const filter = { isActive: true };

    if (category) filter.category = category;
    if (minPrice || maxPrice) {
      filter.price = {};
      if (minPrice) filter.price.$gte = Number(minPrice);
      if (maxPrice) filter.price.$lte = Number(maxPrice);
    }
    if (featured !== undefined) filter.featured = featured === 'true';
    if (search) {
      filter.$text = { $search: search };
    }

    // Build sort object
    const sort = {};
    sort[sortBy] = sortOrder === 'desc' ? -1 : 1;

    // Execute query with pagination
    const products = await Product.find(filter)
      .populate('category', 'name slug')
      .sort(sort)
      .limit(limit * 1)
      .skip((page - 1) * limit)
      .exec();

    // Get total count for pagination
    const total = await Product.countDocuments(filter);

    res.json({
      products,
      totalPages: Math.ceil(total / limit),
      currentPage: page,
      total
    });

  } catch (error) {
    console.error('Get products error:', error);
    res.status(500).json({ message: 'Server error', error: error.message });
  }
});

// @route   GET /api/products/:id
// @desc    Get single product
// @access  Public
router.get('/:id', async (req, res) => {
  try {
    const product = await Product.findById(req.params.id)
      .populate('category', 'name slug description');

    if (!product) {
      return res.status(404).json({ message: 'Product not found' });
    }

    res.json(product);
  } catch (error) {
    console.error('Get product error:', error);
    res.status(500).json({ message: 'Server error' });
  }
});

// @route   POST /api/products
// @desc    Create new product
// @access  Admin
router.post('/', denyAdmin, async (req, res) => {
  try {
    const product = new Product(req.body);
    await product.save();

    const populatedProduct = await Product.findById(product._id)
      .populate('category', 'name slug');

    res.status(201).json({
      message: 'Product created successfully',
      product: populatedProduct
    });

  } catch (error) {
    console.error('Create product error:', error);
    res.status(500).json({ message: 'Server error', error: error.message });
  }
});

// @route   PUT /api/products/:id
// @desc    Update product
// @access  Admin
router.put('/:id', denyAdmin, async (req, res) => {
  try {
    const product = await Product.findByIdAndUpdate(
      req.params.id,
      req.body,
      { new: true, runValidators: true }
    ).populate('category', 'name slug');

    if (!product) {
      return res.status(404).json({ message: 'Product not found' });
    }

    res.json({
      message: 'Product updated successfully',
      product
    });

  } catch (error) {
    console.error('Update product error:', error);
    res.status(500).json({ message: 'Server error', error: error.message });
  }
});

// @route   DELETE /api/products/:id
// @desc    Delete product (soft delete)
// @access  Admin
router.delete('/:id', denyAdmin, async (req, res) => {
  try {
    const product = await Product.findByIdAndUpdate(
      req.params.id,
      { isActive: false },
      { new: true }
    );

    if (!product) {
      return res.status(404).json({ message: 'Product not found' });
    }

    res.json({ message: 'Product deleted successfully' });

  } catch (error) {
    console.error('Delete product error:', error);
    res.status(500).json({ message: 'Server error' });
  }
});

// @route POST /api/products/:id/stock
// @desc Update product stock atomically
// @access Internal service only
router.post('/:id/stock', serviceAuth, async (req, res) => {
  try {
    const { stock, operation = 'set' } = req.body;

    // Validate product ID
    if (!mongoose.isObjectIdOrHexString(req.params.id)) {
      return res.status(400).json({
        message: 'Invalid product ID'
      });
    }

    // Validate stock quantity
    if (
      typeof stock !== 'number' ||
      !Number.isSafeInteger(stock) ||
      stock < 0
    ) {
      return res.status(400).json({
        message: 'Stock must be a non-negative integer'
      });
    }

    if (!['add', 'subtract', 'set'].includes(operation)) {
      return res.status(400).json({
        message: 'Invalid stock operation'
      });
    }

    let product;

    if (operation === 'subtract') {
      product = await Product.findOneAndUpdate(
        {
          _id: req.params.id,
          'inventory.stock': { $gte: stock }
        },
        {
          $inc: { 'inventory.stock': -stock }
        },
        {
          new: true,
          runValidators: true
        }
      );

      if (!product) {
        const exists = await Product.exists({
          _id: req.params.id
        });

        return res.status(exists ? 409 : 404).json({
          message: exists
            ? 'Insufficient stock'
            : 'Product not found'
        });
      }

    } else if (operation === 'add') {
      product = await Product.findByIdAndUpdate(
        req.params.id,
        {
          $inc: { 'inventory.stock': stock }
        },
        {
          new: true,
          runValidators: true
        }
      );

    } else {
      product = await Product.findByIdAndUpdate(
        req.params.id,
        {
          $set: { 'inventory.stock': stock }
        },
        {
          new: true,
          runValidators: true
        }
      );
    }

    if (!product) {
      return res.status(404).json({
        message: 'Product not found'
      });
    }

    res.json({
      message: 'Stock updated successfully',
      stock: product.inventory.stock
    });

  } catch (error) {
    console.error('Update stock error:', error);

    res.status(500).json({
      message: 'Server error'
    });
  }
});

module.exports = router;