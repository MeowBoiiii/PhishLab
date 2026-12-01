const API_BASE_URL = 'http://localhost:8000/api/v1';

export async function apiFetch(endpoint, options = {}, navigate = null) {
  const token = localStorage.getItem('access_token') || localStorage.getItem('token');

  const headers = {
    'Content-Type': 'application/json',
    ...options.headers,
  };

  if (token) {
    headers['Authorization'] = `Bearer ${token}`;
  }

  try {
    const response = await fetch(`${API_BASE_URL}${endpoint}`, {
      ...options,
      headers,
    });

    if (navigate) {
      if (response.status === 401) {
        localStorage.removeItem('access_token');
        localStorage.removeItem('token');
        navigate('/401');
        return null;
      }
      if (response.status === 403) {
        navigate('/403');
        return null;
      }
      if (response.status >= 500) {
        navigate('/500');
        return null;
      }
    }

    return response;
  } catch (error) {
    // Gdy serwer FastAPI jest wyłączony lub brak połączenia
    if (navigate) {
      navigate('/503');
    }
    throw error;
  }
}