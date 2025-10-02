require('dotenv').config();
const express = require('express');
const mongoose = require('mongoose');
const cors = require('cors');

const app = express();
app.use(cors());
app.use(express.json());

// ********* TO BE CONFIGURED WITH TOOLS AND STROKES TO UPDATE TO DATABASE!

// // Connect to MongoDB
// const mongoUri = process.env.MONGODB_URI;
// if (!mongoUri) {
//   console.error('Missing MONGODB_URI in environment'); 
//   process.exit(1);
// }

// mongoose.connect(mongoUri, { useNewUrlParser: true, useUnifiedTopology: true })
//   .then(() => console.log('Connected to MongoDB'))
//   .catch(err => { console.error('MongoDB connection error:', err); process.exit(1); });


// const boardSchema = new mongoose.Schema({
//   name: String,
//   strokes: Array, 
// });
// const Board = mongoose.model('Board', boardSchema);

// // Save board
// app.post('/boards', async (req, res) => {
//   const { name, strokes } = req.body;
//   const board = new Board({ name, strokes });
//   await board.save();
//   res.json(board);
// });

// // Get all boards
// app.get('/boards', async (req, res) => {
//   const boards = await Board.find();
//   res.json(boards);
// });

// // Get one board by ID
// app.get('/boards/:id', async (req, res) => {
//   const board = await Board.findById(req.params.id);
//   res.json(board);
// });

// // Update a board
// app.put('/boards/:id', async (req, res) => {
//   const board = await Board.findByIdAndUpdate(req.params.id, req.body, { new: true });
//   res.json(board);
// });

// 4. Start server
const PORT = 3000;
app.listen(PORT, () => console.log(`Server running on port ${PORT}`));
