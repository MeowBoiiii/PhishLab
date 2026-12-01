import React from 'react';
import { BrowserRouter, Routes, Route, Link } from 'react-router-dom';
import Login from './views/Login';
import DashboardMockup from './views/DashboardMockup';
import CampaignCreator from './views/CampaignCreator';
import ErrorPage from './views/ErrorPage';

function ProtectedRoute({ children }) {
  const token = localStorage.getItem('access_token') || localStorage.getItem('token');
  if (!token) {
    return <ErrorPage code={401} />;
  }
  return children;
}

export default function App() {
  return (
    <BrowserRouter>
      <div className="min-h-screen bg-gray-50 flex flex-col">
        <nav className="bg-blue-800 text-white p-4 shadow flex gap-4">
          <Link to="/" className="font-bold">PhishLab</Link>
          <Link to="/login" className="hover:underline">Logowanie</Link>
          <Link to="/dashboard" className="hover:underline">Dashboard</Link>
          <Link to="/kreator" className="hover:underline">Kreator kampanii</Link>
        </nav>
        <div className="flex-grow">
          <Routes>
            <Route path="/" element={<div className="p-8">Witaj w PhishLab - wybierz widok z menu.</div>} />
            <Route path="/login" element={<Login />} />
            <Route
              path="/dashboard"
              element={
                <ProtectedRoute>
                  <DashboardMockup />
                </ProtectedRoute>
              }
            />
            <Route
              path="/kreator"
              element={
                <ProtectedRoute>
                  <CampaignCreator />
                </ProtectedRoute>
              }
            />

            <Route path="/error/:code" element={<ErrorPage />} />
            <Route path="/401" element={<ErrorPage code={401} />} />
            <Route path="/403" element={<ErrorPage code={403} />} />
            <Route path="/500" element={<ErrorPage code={500} />} />
            <Route path="/503" element={<ErrorPage code={503} />} />

            <Route path="*" element={<ErrorPage code={404} />} />
          </Routes>
        </div>
      </div>
    </BrowserRouter>
  );
}