import express from 'express';
import cors from 'cors';
import homeRoutes from './routes/home.js';
import exploreRoutes from './routes/explore.js';
import animeRoutes from './routes/anime.js';
import systemRoutes from './routes/system.js';
import { errorHandler, notFoundHandler } from './middlewares/errorHandler.js';

const app = express();

app.use(cors());
app.use(express.json());

app.use('/api', systemRoutes);
app.use('/api', homeRoutes);
app.use('/api', exploreRoutes);
app.use('/api', animeRoutes);

app.use(notFoundHandler);
app.use(errorHandler);

export default app;
