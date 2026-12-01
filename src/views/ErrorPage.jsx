import React from 'react';
import { Link, useParams } from 'react-router-dom';

const ERROR_CONFIG = {
  400: {
    title: 'Nieprawidłowe żądanie',
    message: 'Serwer nie zrozumiał tego zapytania. Sprawdź poprawność formularza lub parametrów.',
    badge: 'bg-amber-100 text-amber-800',
  },
  401: {
    title: 'Wymagane logowanie',
    message: 'Twoja sesja wygasła lub nie jesteś zalogowany. Zaloguj się ponownie, aby kontynuować.',
    badge: 'bg-amber-100 text-amber-800',
    ctaText: 'Przejdź do logowania',
    ctaLink: '/login',
  },
  403: {
    title: 'Brak dostępu',
    message: 'Złapany! Nie masz uprawnień administratora do przeglądania tej sekcji.',
    badge: 'bg-red-100 text-red-700',
  },
  404: {
    title: 'Nie znaleziono strony',
    message: 'Wygląda na to, że kliknąłeś podejrzany link, który prowadzi donikąd.',
    badge: 'bg-red-100 text-red-700',
  },
  418: {
    title: 'Jestem czajnikiem',
    message: 'Błąd 418 (I’m a teapot) – serwer odmawia parzenia kawy, a tym bardziej wysyłania phishingu.',
    badge: 'bg-teal-100 text-teal-800',
  },
  500: {
    title: 'Wewnętrzny błąd serwera',
    message: 'Coś poszło nie tak po stronie backendu FastAPI. Nasz zespół już gasi pożar.',
    badge: 'bg-purple-100 text-purple-800',
  },
  503: {
    title: 'Usługa tymczasowo niedostępna',
    message: 'Serwer jest przeciążony lub trwa przerwa techniczna. Spróbuj ponownie za chwilę.',
    badge: 'bg-gray-200 text-gray-800',
  },
};

export default function ErrorPage({ code: propCode }) {
  const { code: paramCode } = useParams();
  const activeCode = Number(propCode || paramCode) || 404;

  const config = ERROR_CONFIG[activeCode] || {
    title: 'Nieoczekiwany błąd',
    message: 'Wystąpił nieznany problem podczas przetwarzania żądania.',
    badge: 'bg-red-100 text-red-700',
  };

  return (
    <div className="flex flex-col items-center justify-center min-h-[70vh] px-4 text-center">
      <div className="bg-white p-8 rounded-xl shadow-md max-w-md w-full border border-gray-200">
        <span className={`inline-block px-3 py-1 text-sm font-semibold rounded-full mb-4 ${config.badge}`}>
          Błąd HTTP {activeCode}
        </span>
        <h1 className="text-6xl font-extrabold text-blue-800 mb-2">{activeCode}</h1>
        <h2 className="text-2xl font-bold text-gray-800 mb-3">{config.title}</h2>
        <p className="text-gray-600 mb-6">{config.message}</p>
        <Link
          to={config.ctaLink || '/dashboard'}
          className="inline-block bg-blue-800 text-white font-medium px-6 py-2.5 rounded-lg hover:bg-blue-900 transition"
        >
          {config.ctaText || 'Wróć do bezpiecznej strefy'}
        </Link>
      </div>
    </div>
  );
}