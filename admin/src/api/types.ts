// Типы повторяют схемы из api/openapi.yaml. Позже можно генерировать их автоматически
// (openapi-typescript), чтобы не поддерживать вручную.

export type Role = 'CLIENT' | 'SPECIALIST' | 'SUPPLIER' | 'ADMIN';
export type ModerationStatus = 'DRAFT' | 'PENDING' | 'APPROVED' | 'REJECTED';

export interface AuthResponse {
  accessToken: string;
  refreshToken: string;
  expiresIn: number;
  user: Me;
}

export interface Me {
  id: string;
  phone?: string | null;
  email?: string | null;
  fullName: string;
  roles: Role[];
}

export interface PageResponse<T> {
  page: number;
  size: number;
  totalItems: number;
  totalPages: number;
  items: T[];
}

export interface ApiErrorBody {
  code: string;
  message: string;
}

export interface Dashboard {
  ordersTotal: number;
  ordersCompleted: number;
  gmv: number;
  commissionEarned: number;
  shopRevenue: number;
  shopMargin: number;
  newUsers: number;
  pendingSpecialists: number;
}

export interface SpecialistDocument {
  id: string;
  docType: string;
  fileId: string;
}

/** Анкета мастера для админа (AdminProfileResponse на бэке). */
export interface AdminSpecialist {
  userId: string;
  fullName: string;
  phone?: string | null;
  email?: string | null;
  cityName: string;
  categoryNames: string[];
  bio?: string | null;
  experienceYears?: number | null;
  hourlyRateFrom?: number | null;
  moderationStatus: ModerationStatus;
  moderationComment?: string | null;
  documents: SpecialistDocument[];
  updatedAt: string;
}
