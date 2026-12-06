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

export interface SpecialistProfile {
  userId: string;
  fullName: string;
  cityId: number;
  categoryIds: number[];
  bio?: string;
  experienceYears?: number;
  moderationStatus: ModerationStatus;
  moderationComment?: string | null;
  documents: { id: string; docType: string; fileId: string }[];
}
