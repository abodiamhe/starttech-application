import axios from 'axios';

// Relative base URL. In production CloudFront serves the app and forwards /api/*
// to the backend on the same address. In development, Vite forwards it (vite.config.ts).
export const apiClient = axios.create({
    baseURL: '/api/v1',
    withCredentials: true, // Crucial for httpOnly cookies
});