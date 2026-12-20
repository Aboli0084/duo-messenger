export type AdminRole =
  | 'owner'
  | 'admin'
  | 'tech_operator'
  | 'support'
  | 'moderator'
  | 'analyst';

export interface AuthClaims {
  sub: string; // uid
  device_id?: string;
  role?: AdminRole;
  is_admin?: boolean;
  exp: number;
  iat: number;
}

export interface Env {
  DB: D1Database;
  MEDIA_BUCKET?: R2Bucket;
  AUTH_JWT_SECRET: string;
  ADMIN_JWT_SECRET: string;
  PUBLIC_FIREBASE_WEB_KEY?: string;
  PUBLIC_FIREBASE_PROJECT_ID?: string;
  ENVIRONMENT?: string;
  MAX_OFFLINE_TTL_DAYS?: string;
  MAX_FILE_BYTES?: string;
  BACKUP_RETENTION_HOURS?: string;
}

export interface ProviderRow {
  provider_id: string;
  provider_type: string;
  account_label: string;
  endpoint_url: string;
  status: 'healthy' | 'degraded' | 'quota_exhausted' | 'offline';
  daily_requests: number;
  daily_request_limit: number;
  storage_bytes: number;
  storage_limit_bytes: number;
  priority: number;
  last_checked_at: number;
}
