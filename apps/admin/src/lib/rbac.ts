export type AdminRole =
  | 'owner'
  | 'admin'
  | 'tech_operator'
  | 'support'
  | 'moderator'
  | 'analyst';

export interface RoleCapabilities {
  role: AdminRole;
  label: string;
  canViewOverview: boolean;
  canManageProviders: boolean;
  canManageUsers: boolean;
  canModerateReports: boolean;
  canHandleSupport: boolean;
  canViewAuditLogs: boolean;
  canReadPrivateMessages: false; // Strictly impossible by architecture
}

export const RBAC_MATRIX: Record<AdminRole, RoleCapabilities> = {
  owner: {
    role: 'owner',
    label: 'Owner',
    canViewOverview: true,
    canManageProviders: true,
    canManageUsers: true,
    canModerateReports: true,
    canHandleSupport: true,
    canViewAuditLogs: true,
    canReadPrivateMessages: false,
  },
  admin: {
    role: 'admin',
    label: 'Administrator',
    canViewOverview: true,
    canManageProviders: true,
    canManageUsers: true,
    canModerateReports: true,
    canHandleSupport: true,
    canViewAuditLogs: true,
    canReadPrivateMessages: false,
  },
  tech_operator: {
    role: 'tech_operator',
    label: 'Technical Operator',
    canViewOverview: true,
    canManageProviders: true,
    canManageUsers: false,
    canModerateReports: false,
    canHandleSupport: false,
    canViewAuditLogs: false,
    canReadPrivateMessages: false,
  },
  support: {
    role: 'support',
    label: 'Support',
    canViewOverview: true,
    canManageProviders: false,
    canManageUsers: true,
    canModerateReports: false,
    canHandleSupport: true,
    canViewAuditLogs: false,
    canReadPrivateMessages: false,
  },
  moderator: {
    role: 'moderator',
    label: 'Moderator',
    canViewOverview: true,
    canManageProviders: false,
    canManageUsers: false,
    canModerateReports: true,
    canHandleSupport: false,
    canViewAuditLogs: false,
    canReadPrivateMessages: false,
  },
  analyst: {
    role: 'analyst',
    label: 'Analyst',
    canViewOverview: true,
    canManageProviders: false,
    canManageUsers: false,
    canModerateReports: false,
    canHandleSupport: false,
    canViewAuditLogs: false,
    canReadPrivateMessages: false,
  },
};

export function quotaStatus(used: number, limit: number): {
  percent: number;
  level: 'ok' | 'warning_70' | 'high_85' | 'critical_95' | 'exhausted';
} {
  if (limit <= 0) return { percent: 100, level: 'exhausted' };
  const percent = Math.min(100, Math.round((used / limit) * 100));
  if (percent >= 100) return { percent, level: 'exhausted' };
  if (percent >= 95) return { percent, level: 'critical_95' };
  if (percent >= 85) return { percent, level: 'high_85' };
  if (percent >= 70) return { percent, level: 'warning_70' };
  return { percent, level: 'ok' };
}
