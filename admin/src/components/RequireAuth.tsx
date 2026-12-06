import type { ReactNode } from 'react';
import { Navigate } from 'react-router-dom';
import { tokens } from '../api/client';

/** Пускает внутрь только с токеном. Роль ADMIN проверяется при входе и на бэке (hasRole). */
export function RequireAuth({ children }: { children: ReactNode }) {
  if (!tokens.access) return <Navigate to="/login" replace />;
  return <>{children}</>;
}
